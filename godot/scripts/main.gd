extends Node2D
## Mondo esterno vasto (7 regioni) + dungeon, tutto generato da codice.

# dimensioni del mondo (tile) e fattore di scala del disegno originale (300 x 220)
const WORLD_W := 960
const WORLD_H := 704
const WS := 3.2
const CH := 32
const RoadNetwork = preload("res://scripts/road_network.gd")
const PHASE_TITLES := ["PLAN 9 FROM OUTER TIME", "ARMY OF DUMBNESS"]   # un titolo per fase, mostrato nelle schermate di caricamento
const LOADING_MIN_MS := 3000        # il titolo resta leggibile; se la generazione dura di piu' non si aggiunge attesa
# centri delle regioni nel disegno originale (indice = id bioma in Game.BIO)
const BASE_SEEDS := [Vector2i(45, 185), Vector2i(130, 170), Vector2i(55, 105), Vector2i(140, 100),
	Vector2i(245, 115), Vector2i(245, 45), Vector2i(245, 190)]
const BASE_RIVERS := [
	[Vector2i(95, 4), Vector2i(90, 50), Vector2i(94, 100), Vector2i(88, 150), Vector2i(92, 216)],
	[Vector2i(195, 4), Vector2i(190, 60), Vector2i(196, 110), Vector2i(192, 160), Vector2i(198, 216)],
]
var SEEDS: Array[Vector2i] = []
var ENTR := {}
var RIVERS: Array = []
var PASSAGES: Array = []


func init_layout() -> void:
	SEEDS.clear()
	for v in BASE_SEEDS:
		SEEDS.append(Vector2i(roundi(v.x * WS), roundi(v.y * WS)))
	# gli ingressi restano alla stessa distanza dal proprio centro regione
	ENTR = {"d0": SEEDS[2] + Vector2i(-3, 45), "d1": SEEDS[1] + Vector2i(22, -22), "d2": SEEDS[4] + Vector2i(27, -17),
		"d3": SEEDS[6] + Vector2i(35, 15), "dF": SEEDS[3] + Vector2i(10, -72), "d4": SEEDS[2] + Vector2i(-25, -37),
		"d5": SEEDS[3] + Vector2i(25, -34), "d6": SEEDS[5] + Vector2i(25, -27),
		"d7": SEEDS[1] + Vector2i(-22, 18)}
	RIVERS = []
	for rv in BASE_RIVERS:
		var pts: Array = []
		for pt in rv:
			pts.append(Vector2i(roundi(pt.x * WS), roundi(pt.y * WS)))
		RIVERS.append(pts)
	bio_w = BIO_W.duplicate()
	var lay: Dictionary = edits_data().get("layout", {})
	if lay.has("seeds") and (lay["seeds"] as Array).size() == SEEDS.size():
		for i in SEEDS.size():
			SEEDS[i] = Vector2i(int(lay["seeds"][i][0]), int(lay["seeds"][i][1]))
		ENTR = {"d0": SEEDS[2] + Vector2i(-3, 45), "d1": SEEDS[1] + Vector2i(22, -22), "d2": SEEDS[4] + Vector2i(27, -17),
			"d3": SEEDS[6] + Vector2i(35, 15), "dF": SEEDS[3] + Vector2i(10, -72), "d4": SEEDS[2] + Vector2i(-25, -37),
			"d5": SEEDS[3] + Vector2i(25, -34), "d6": SEEDS[5] + Vector2i(25, -27),
		"d7": SEEDS[1] + Vector2i(-22, 18)}
	if lay.has("weights") and (lay["weights"] as Array).size() == bio_w.size():
		bio_w = (lay["weights"] as Array).duplicate()
	if lay.has("rivers"):
		RIVERS = []
		for rv in lay["rivers"]:
			var pts2: Array = []
			for pt in rv:
				pts2.append(Vector2i(int(pt[0]), int(pt[1])))
			RIVERS.append(pts2)
	PASSAGES = [
		{"id": "p_bosco", "a": SEEDS[2] + Vector2i(-17, -17), "b": SEEDS[3] + Vector2i(-16, -40), "msg": "UN PASSAGGIO SOTTO IL FIUME"},
		{"id": "p_est", "a": SEEDS[4] + Vector2i(-13, 25), "b": SEEDS[6] + Vector2i(-17, -22), "msg": "UNA GALLERIA FRA LE ROVINE E LE FONDERIE"},
	]


# collegamenti fra le regioni (indici di SEEDS). I fiumi dividono il mondo in ovest / centro / est.
# peso di ciascuna regione (la vetta gelata e' solo una sacca a nord)
const BIO_W := [1.0, 1.1, 1.1, 1.1, 1.15, 0.55, 0.95]
var bio_w: Array = BIO_W.duplicate()
var bio_ovr := PackedByteArray()
# luoghi "firma": una sfida unica per regione (ondate di nemici; premio alla fine)
const ARENAS := [
	{"id": "a_vil", "n": "LA CAMPANA DEI CONDANNATI", "si": 0, "off": Vector2i.ZERO, "cella": Vector2i(296, 500), "mode": "bell", "r": 6.0, "ring": ["barrel_top", "crate_top", "skullpile"], "rn": 8,
		"waves": [[["skeleton", 5]], [["zombie", 3], ["skel_archer", 3]], [["berserker", 1], ["skeleton", 3]]], "rel": 1, "wpn": 2, "souls": 400},
	{"id": "a_cim", "n": "IL VEGLIONE DEI MORTI", "si": 1, "off": Vector2i(-16, -22), "mode": "enter", "r": 7.0, "ring": ["tomb", "statue_top", "tomb"], "rn": 10,
		"waves": [[["skeleton", 5]], [["ghoul", 3], ["skel_archer", 2]], [["wraith", 2], ["knight_fallen", 1]]], "rel": 1, "wpn": 3, "souls": 500},
	{"id": "a_bosco", "n": "L'ALBERO DEGLI IMPICCATI", "si": 2, "off": Vector2i(-14, 22), "mode": "enter", "r": 7.0, "ring": ["top_dead_0", "skullpile", "coffin", "top_dead_1"], "rn": 9,
		"waves": [[["ghoul", 3], ["wolf", 2]], [["cultist", 4], ["wolf", 2]], [["reaper", 1], ["ghoul", 2]]], "rel": 2, "wpn": 2, "souls": 600},
	{"id": "a_gelo", "n": "L'ARENA DEL GELO", "si": 5, "off": Vector2i(-14, 16), "mode": "enter", "r": 7.0, "ring": ["crystal_top_ice", "menhir_top_ice"], "rn": 8,
		"waves": [[["wraith", 3], ["wisp", 2]], [["frost_mage", 1], ["gargoyle", 2]], [["frost_mage", 1], ["wraith", 3]]], "rel": 1, "wpn": 3, "souls": 800},
	{"id": "a_fond", "n": "LA FOSSA DELLE CALDAIE", "si": 6, "off": Vector2i(0, -36), "mode": "enter", "r": 7.0, "ring": ["brazier", "anvil_top", "barrel_top"], "rn": 8,
		"waves": [[["imp", 4], ["ooze", 2]], [["berserker", 1], ["imp", 3]], [["abomination", 1], ["gargoyle", 2]]], "rel": 2, "wpn": 3, "souls": 900},
]
# missioni date dagli abitanti, in base al mestiere
const QT := {
	"contadina": {"type": "poi_find", "poi": ["family", "church", "altar", "well", "gallows", "mounds", "witch", "crossroads", "obelisks"], "n": 1, "txt": "MIO MARITO E' SPARITO. DICONO SIA ANDATO A: %s", "rs": 220, "rr": 0, "rw": 0},
	"cacciatore": {"type": "hunt", "kind": "deer", "n": 2, "txt": "CACCIA 2 CERVI NEL BOSCO", "rs": 220, "rr": 1, "rw": 0},
	"guardia": {"type": "poi_clear", "poi": ["bandits", "tower", "cave", "toll", "caravan", "quarry"], "n": 1, "txt": "LIBERA: %s", "rs": 340, "rr": 1, "rw": 0},
	"contadino": {"type": "poi_fetch", "poi": ["farm", "mill", "hamlet", "barn", "orchard", "scarecrow", "hermit"], "n": 1, "txt": "RITROVA IL MIO FAGOTTO: %s", "rs": 240, "rr": 0, "rw": 0},
	"fabbro": {"type": "poi_fetch", "poi": ["mine", "ruin", "tower", "quarry"], "n": 1, "txt": "RECUPERA I MIEI ATTREZZI: %s", "rs": 280, "rr": 0, "rw": 2},
	"monaco": {"type": "poi_clear", "poi": ["church", "altar", "family", "witch", "gallows", "mounds", "obelisks"], "n": 1, "txt": "PURIFICA: %s", "rs": 320, "rr": 1, "rw": 0},
	"anziano": {"type": "visit", "n": 1, "txt": "RAGGIUNGI IL VEGLIONE DEI MORTI", "rs": 260, "rr": 1, "rw": 0},
}
# materiali raccoglibili e ricette (facoltative) per il crafting ai campi
const MAT_ORDER := ["erba", "fungo", "legna", "minerale", "pelle", "carne", "osso"]
const MAT_NAMES := {"erba": "ERBE", "fungo": "FUNGHI", "legna": "LEGNA", "minerale": "MINERALE", "pelle": "PELLE", "carne": "CARNE", "osso": "OSSA",
	"cristallo": "CRISTALLI LUMINOSI", "lente": "LENTI"}
const RECIPES := [
	{"id": "infuso", "n": "INFUSO CURATIVO", "d": "+1 FIALA (FINO AL MASSIMO)", "cost": {"erba": 2}},
	{"id": "arrosto", "n": "ARROSTO", "d": "RECUPERI IL 45% DELLA VITA SUBITO", "cost": {"carne": 1, "legna": 1}},
	{"id": "forza", "n": "TONICO DI FORZA", "d": "+25% DANNO PER 4 MINUTI", "cost": {"erba": 2, "fungo": 1}},
	{"id": "pelle", "n": "CONCIA DI PELLE", "d": "-20% DANNI SUBITI PER 4 MINUTI", "cost": {"pelle": 2, "osso": 1}},
	{"id": "fuoco", "n": "OLIO INFUOCATO", "d": "L'ARMA BRUCIA I NEMICI PER 4 MINUTI", "cost": {"legna": 2, "osso": 1}},
	{"id": "affila", "n": "AFFILA L'ARMA", "d": "+6% DANNO ALL'ARMA (MAX 5 VOLTE)", "cost": {"minerale": 3, "legna": 1}},
	{"id": "reliquia", "n": "AMULETO D'OSSA", "d": "UNA RELIQUIA CASUALE", "cost": {"osso": 5, "erba": 3, "minerale": 2}},
]
const ROADS := [[0, 1], [1, 3], [0, 2], [3, 4], [4, 5], [4, 6], [1, 6], [2, 3]]
# cancelli sui ponti: "req" = boss da sconfiggere, "side" = lato da cui si apre ("E" = solo da est)
const GATE_DEF := [
	{"id": "g_cat", "road": 3, "req": "boss_wraith", "side": "", "msg": "SIGILLATO: SCONFIGGI IL CUSTODE DEL CIMITERO"},
	{"id": "g_bosco", "road": 7, "req": "", "side": "E", "msg": "SI APRE SOLO DALL'ALTRO LATO"},
	{"id": "g_forge", "road": 6, "req": "", "side": "E", "msg": "SI APRE SOLO DALL'ALTRO LATO"},
]
const LORE := [
	"ANZIANO: La cenere cadde sulla valle, e i morti si destarono.",
	"ANZIANO: Tre custodi sorvegliano i sigilli: nel cimitero, nella cattedrale, nelle forge.",
	"ANZIANO: Solo chi li abbatte potra' aprire la cripta del Signore.",
	"ANZIANO: Dormi negli accampamenti. Gli istanti perduti si recuperano, se hai coraggio.",
	"ANZIANO: Cerca nei luoghi nascosti: ci sono grazie dimenticate.",
]

const STORY := [
	"VESPRA. LA CENERE SCENDE DA TRE NOTTI E I MORTI NON RESTANO PIU' SOTTOTERRA.",
	"",
	"KILGORE T. SI SVEGLIA IN UNA CELLA, LE MANI SPORCHE DI TERRA DI TOMBA.",
	"NON RICORDA COME CI SIA FINITO. RICORDA UN SOLO NOME:",
	"QUELLO DEL SIGNORE DELLA CRIPTA.",
	"",
	"UNA VOCE SOTTO LE PIETRE LO CHIAMA PER NOME.",
	"I VIVI LA CHIAMANO MAGIA. LUI SA CHE E' UN DEBITO.",
	"",
	"ESCI DALLE CELLE: SCONFIGGI IL CARCERIERE.",
	"POI SCENDI NELLA CRIPTA E SCOPRI CHI HA CHIAMATO CHI.",
	"",
	"DORMI AI FALO' PER CRESCERE. LE RELIQUIE TI ASPETTANO.",
]

var DUNS := {
	"d0": {"n": "LE CELLE DEL RISVEGLIO", "rows": [0, 0, 1], "boss": "boss_jailer", "rooms": 6, "mult": 0.85, "bio": 0,
		"amb": Color(0.17, 0.15, 0.22)},
	"d1": {"n": "CRIPTA DEL CIMITERO", "rows": [0, 0, 1], "boss": "boss_wraith", "rooms": 12, "mult": 1.3, "bio": 1,
		"amb": Color(0.14, 0.15, 0.30)},
	"d2": {"n": "CATTEDRALE SOMMERSA", "rows": [3, 0, 3], "boss": "boss_gargoyle", "rooms": 14, "mult": 2.0, "bio": 4,
		"amb": Color(0.20, 0.14, 0.26)},
	"d3": {"n": "LE FORGE PROFONDE", "rows": [11, 11, 0], "boss": "boss_forge", "rooms": 14, "mult": 2.7, "bio": 6,
		"amb": Color(0.26, 0.13, 0.12)},
	"d4": {"n": "IL COVO DELL'IMPICCATO", "rows": [0, 2, 0], "boss": "boss_hanged", "rooms": 12, "mult": 1.9, "bio": 2,
		"amb": Color(0.10, 0.15, 0.13), "tint": Color(0.8, 1.0, 0.8)},
	"d5": {"n": "LE CAVERNE DELLA MELMA", "rows": [0, 1, 0], "boss": "boss_ooze", "rooms": 12, "mult": 2.0, "bio": 3,
		"amb": Color(0.11, 0.18, 0.15), "tint": Color(0.6, 1.0, 0.7)},
	"d6": {"n": "IL TRONO DI GHIACCIO", "rows": [3, 0, 3], "boss": "boss_yeti", "rooms": 14, "mult": 2.8, "bio": 5,
		"amb": Color(0.14, 0.18, 0.28), "tint": Color(0.7, 0.9, 1.4)},
	"d7": {"n": "IL CAMPANILE CADUTO", "rows": [0], "boss": "boss_campanaro", "rooms": 2, "mult": 1.6, "bio": 1,
		"amb": Color(0.17, 0.14, 0.26)},
	"dF": {"n": "LA CRIPTA DEL SIGNORE", "rows": [2, 1, 0], "boss": "vampire", "rooms": 18, "mult": 3.5, "bio": 1,
		"amb": Color(0.16, 0.10, 0.22)},
}

var grid := PackedByteArray()      # 0 bloccato, 1 percorribile
var room_of := PackedInt32Array()
var biome := PackedByteArray()
var road := PackedByteArray()
var cobble := PackedByteArray()
var water := PackedByteArray()
var bridge := PackedByteArray()
var reach := PackedByteArray()
var outside := PackedByteArray()
var arenas: Array = []
var passages := {}                  # id scala -> cella dell'altra estremita'
var ovr := PackedByteArray()             # 0 nessuna, 1 forza terreno libero, 2 forza ostacolo/acqua
var gen_chunks := {}                     # chunk -> false = solo terreno, true = completo
var eager_chunks: Array = []
var gn_nz: FastNoiseLite
var gn_wz: FastNoiseLite
var gn_cz: FastNoiseLite
var spawn_buckets := {}
var spawn_indexed := 0
var stream_pc := Vector2i(-9999, -9999)
var world_cache := {}
var fin_prof := [0, 0]
var stream_i := 0
var stream_path: Array = []
var stream_max := 0
var stream_last := 0
var pois: Array = []
var poi_buckets := {}
var poi_t := 0.0
var micro_rng := RandomNumberGenerator.new()
var nook_count := 0
var spawn_t := 0.0
var gate_cell := {}                 # id cancello -> cella centrale sul ponte
var road_paths := {}
var world_plan := {}                  # grandi strutture e cimiteri veri, decisi prima di costruire (world_plan.gd)
var main_road_cells := {}             # celle dell'asse delle vie principali (riempito alla prima richiesta)
var trails: Array = []                # assi dei sentieri verso gli ingressi (celle, in ordine): il 3D li disegna
var landmark_cells := {}              # celle occupate dagli oggetti che il 3D disegna: il motore le lascia libere
var placing_scatter := false          # si stanno spargendo oggetti a caso (restano al 3D, vedi w3d_landmarks.gd)
var landmarks: Array = []             # oggetti delle zone unificate (w3d_landmarks.gd): il 3D li disegna dove li mette la logica
var map_doors: Array = []             # porte degli edifici della mappa: il 3D ricrea l'elenco delle porte e deve riaverle
var road_links := {}                # id luogo -> accesso e sentiero secondario generato
var road_keep := {}                 # asse dei sentieri secondari: arredo e vegetazione non lo occupano
var block := {}                    # Vector2i -> true (oggetti solidi)
var rooms: Array[Rect2i] = []
var themes: Array[int] = []
var player: Player
var active_chrono_bubble: ChronoBubble
var enemies: Array = []
var props: Array = []
var pickups: Array = []              # anime e monete a terra (la grafica 3D del mondo aperto le legge da qui)
var boss: Enemy = null
var ents: Node2D
var fx: Node2D
var hud: Hud
var ground_only := false          # debug: solo il terreno, senza luci ne' interfaccia (per --groundshot)
var cm: CanvasModulate
var fog_rect: ColorRect
var fog_mat: ShaderMaterial
var fog_d := 0.3
const FOG_BIO := [0.30, 0.52, 0.42, 0.58, 0.32, 0.26, 0.10]
var fade: ColorRect
var phase := 0                      # indice in PHASE_TITLES
var loading_since := 0
var loading_title := false           # il titolo della fase compare solo uscendo dalla prigione nel mondo esterno
var story_clearing := false         # la Radura in corso fa parte della storia (la vittoria va salvata)
var deferred_chunks := {}           # blocchi "eager" non ancora completati: si completano quando ci si avvicina
var area_nodes: Array = []
var flick: Array = []              # [luce, energia base, fase]
var state := "play"
var over_t := 0.0
var msg := ""
var msg_t := 0.0
var shake_v := 0.0
var death_area := ""          # dove si e' morti (serve al respawn prima dell'ufo)
var death_pos := Vector2.ZERO
var hitstop_t := 0.0
var last_ms := 0
var t := 0.0
var world_seed := 1
var area := ""
var dun: Dictionary = {}
var persist := {"fires": {}, "opened": {}, "broken": {}, "bosses": {}, "w3d_hp": {}}
var guardians := 0
var last_fire := {}
var returns := {}                  # area -> cella del portale d'ingresso (nel mondo)
var spawns: Array = []
var boss_pos := Vector2.ZERO
var boss_kind := ""
var world_has_cathedral := false
var world_has_rito := false        # il luogo del rito (collina con scalinata, dolmen, lapidi): vedi place_rito
var world_has_torre := false       # il campanile alto e intero a ovest della cattedrale (scalata Atto II)
const TORRE_FP := Vector2i(9, 9)
const RITO_OFF := Vector2i(-39, 0)       # angolo alto a sinistra dell'ingombro, rispetto al centro della foresta
const RITO_FP := Vector2i(26, 26)
const RITO_CIMA := Vector2i(13, 10)      # dove sta la cima della collina dentro l'ingombro
var boss_tint := Color.WHITE
var sfx_node: Sfx = null
var pages_found := 0
var travel_list: Array = []
var travel_sel := 0
var mm_img: Image
var mm_tex: ImageTexture
var seen := PackedByteArray()
var mm_t := 0.0
var cycle := 0
var class_ids := ["cavaliere", "cacciatore", "negromante", "chierico"]
var prompt2 := ""
var exit_cell := Vector2i.ZERO
var reserved := {}
var furn: Array = []
var stuck_t := 0.0
var doors: Array = []
var carved: Array = []
var use_pad := false
var show_fps := false
var settings := {"full": false, "language": "it", "master": 8, "sfx": 8, "amb": 8, "shake": true, "bright": 2, "fps": false, "aim_manual": false, "aim_manual_pad": true, "auto_fire": false, "contorno": false, "gigowatt_lowpoly": true, "antialias": 0, "hud": 0, "tilt": 0, "stile": 0, "inquieto": true, "pennellata": 0, "tratto": 0, "tiltshift": 0, "materia": 1, "materia_base": 1, "grana": 2, "morbida": 0, "vr": false, "vr_luce": 1, "reazioni": true, "celle_viste": false}
var opt_sel := 0
var pause_sel := 0
const DebugMenu := preload("res://scripts/debug_menu.gd")
var debug_group := -1              # -1: la pagina dei gruppi
var debug_prova := false           # si sta provando una fase dal menu debug: la partita salvata non si tocca
var debug_row := 0
var debug_group_row := 0
var debug_list: Array = []
var debug_return_state := "play"
var mm3d: Texture2D = null      # minimappa del mondo 3D (la riempie la skin)
var beast_sel := 0            # bestiario: scheda selezionata
var map_zoom := 0              # mappa del mondo: 0 intera, 1 ingrandita attorno al giocatore
var map_pan := Vector2.ZERO
var seen_load := PackedByteArray()   # esplorazione del mondo letta dal salvataggio
var opt_from := "pause"
var remap_sel := 0              # riga scelta nella schermata di rimappatura (l'ultima = ripristina)
var remap_col := 0              # 0 tastiera, 1 controller
var remap_wait := false         # in attesa del nuovo tasto
var remap_msg := ""
var ctrl_from := "options"
var in_title_menu := false
var lingua_scelta := false         # nelle impostazioni salvate c'e' gia' una lingua
const BRIGHT := [0.8, 0.9, 1.0, 1.12, 1.25, 1.4]
const SOLO_PROVA := {"materia": 1, "reazioni": true, "tiltshift": 0, "fps": false}
var OPTIONS: Array = VOCI_OPZIONI.filter(func(o: Dictionary) -> bool: return o["k"] != "vr_luce")      # la luce della stanza compare solo in VR
const VOCI_OPZIONI := [
	{"k": "full", "n": "SCHERMO INTERO", "t": "toggle"},
	{"k": "language", "n": "LINGUA", "t": "choice"},
	{"k": "master", "n": "VOLUME GENERALE", "t": "slider", "max": 10},
	{"k": "sfx", "n": "VOLUME EFFETTI", "t": "slider", "max": 10},
	{"k": "amb", "n": "VOLUME AMBIENTE", "t": "slider", "max": 10},
	{"k": "shake", "n": "SCUOTIMENTO SCHERMO", "t": "toggle"},
	{"k": "bright", "n": "LUMINOSITA", "t": "slider", "max": 5},
	{"k": "antialias", "n": "ANTIALIAS", "t": "slider", "max": 3},     # 0 spento, poi 2x, 4x, 8x (MSAA)
	{"k": "hud", "n": "INTERFACCIA", "t": "list", "v": ["COMPATTA", "A COMPARSA", "MINIMA"]},
	{"k": "tilt", "n": "CAMERA", "t": "list", "v": ["DALL'ALTO", "72 GRADI", "60 GRADI", "48 GRADI"]},     # anche F4 in partita
	{"k": "aim_manual_pad", "n": "MIRA MANUALE (PAD)", "t": "toggle"},
	{"k": "aim_manual", "n": "MIRA MANUALE (MOUSE)", "t": "toggle"},
	{"k": "auto_fire", "n": "FUOCO AUTOMATICO", "t": "toggle"},
	{"k": "vr", "n": "MODALITA VR (RIAVVIA)", "t": "toggle"},
	{"k": "vr_luce", "n": "LUCE DELLA STANZA (VR)", "t": "list", "v": ["ACCESA", "BASSA", "BASSISSIMA", "SPENTA"]},     # anche F6 o grip sinistro + levetta sinistra
	{"k": "remap", "n": "RIMAPPA TASTI", "t": "action"},
	{"k": "ctrl", "n": "CONTROLLI", "t": "action"},
	{"k": "back", "n": "INDIETRO", "t": "action"},
]
var wake_t := 0.0
var allies: Array = []
var horde_t := 0.0
var barn_pos := Vector2(-1, -1)      # il granaio del villaggio (celle di gioco), lo imposta la pelle 3D
var horde_age := 0.0      # da quanto dura l'orda: le ondate crescono
var scout: ScoutFx = null
const INTERACT := {"res_erba": 1, "res_fungo": 1, "res_legna": 1, "res_minerale": 1, "bed_top": 1, "qitem": 1, "villager": 1, "bell": 1, "shrine": 1, "key": 1, "lever": 1, "stairs_top": 1, "gate_top": 1, "bonfire": 1, "portal": 1, "elder": 1, "npc": 1, "loot": 1, "dig": 1}
var pick_sel := 0
var lock_pos := Vector2(-9999.0, -9999.0)
var auto_doors := true               # le porte si aprono avvicinandosi (le prove che teletrasportano lo sospendono)
var chain := 0
var chain_t := 0.0
var testing := false
const Tutorial = preload("res://scripts/tutorial.gd")
const UfoFlight = preload("res://scripts/ufo_flight.gd")
var ufo = null      # il mezzo o la modalita' che ha preso il comando: volo, auto, scalata
const CarDrive = preload("res://scripts/car_drive.gd")
var run_mode := true                 # partita a ondate con progressione salvata fuori dalla partita
var run_t := 0.0
var run_stage := 0
var run_revives := 1
var run_acc := 0.0
var run_boss_alive := false
var run_souls_total := 0
var run_result := {}
var run_elite_t := 0.0
var meta := {"ceneri": 0, "runs": 0, "best": 0.0, "wins": 0, "debito_banca": 0, "debito_notti": 0, "debito_partite": 0, "eco": {}}
const RUN_BOSSES := ["boss_wraith", "boss_gargoyle", "boss_forge", "vampire"]
const RUN_BOSS_T := [420.0, 900.0, 1500.0, 2160.0]
var title_sel := 0
var title_save: Dictionary = {}
const SAVE_PATH := "user://crypt_save.json"
const MIN_PLAYED := 30.0
const CHAMP_POOL := [[], ["reaper", "knight_fallen", "plague_doc"], ["plague_doc", "summoner", "knight_fallen"],
	["plague_doc", "abomination", "summoner"], ["reaper", "summoner", "abomination"],
	["frost_mage", "knight_fallen", "abomination"], ["berserker", "abomination", "knight_fallen"]]
var stain: Node2D = null
var stain_data := {}
var death_t := 0.0
var prompt := ""
var picks: Array = []
var near_obj = null
var quest_defs := {}
var quest_items := {}
var mission_test_entries: Array = []
var mission_test_sel := 0
var mission_test_active := false
var mission_test_return_state := "play"
var mission_test_pending: Dictionary = {}
var mission_test_entry: Dictionary = {}
var mission_test_snapshot: Dictionary = {}
var side_road: SideRoad = null        # scorrimento laterale nel mondo in corso (side_road.gd)
var side_scroll_active := false
var side_scroll_mode := ""
var side_scroll_start_x := 0.0
var side_scroll_goal_x := 0.0
var side_scroll_start_y := 0.0
var side_scroll_goal_y := 0.0
var side_scroll_spawn_t := 0.0
var side_scroll_spawn_count := 0
var side_scroll_enemies: Array = []
var side_scroll_drops: Array = []
var side_scroll_ufo: Node3D = null
var side_scroll_bubble: Node3D = null
var side_scroll_temporal_center := Vector2.ZERO
var side_scroll_ufo_t := 0.0
var side_scroll_temporal_shots: Array = []
var side_scroll_laser_target := Vector2.ZERO
var side_scroll_laser_charge := 0.0
var side_scroll_laser_t := 0.0
var side_scroll_laser_cd := 0.0
var side_scroll_laser_damage_cd := 0.0
var side_scroll_weapon_family := ""
var side_scroll_weapon_t := 0.0
var side_scroll_weapon_cd := 0.0
var side_scroll_ufo_hits := 0
var side_scroll_ufo_escape_t := 0.0
var side_scroll_defeat_pending := false
# mira in prima persona contro l'ufo
const TEMPORAL_FPS_SHOTS := 3            # colpi di ogni arma raccolta, da mirare: ogni centro conta
const TEMPORAL_AIM_WEAPON_TIME := 20.0   # secondi per usarla (mirare richiede tempo)
const TEMPORAL_SHOT_SPEED := {"rocket": 34.0, "shotgun": 46.0, "plasma": 56.0, "pistol": 52.0, "laserpistol": 64.0}
## armi che cadono nella radura: famiglia -> modello. Il danno e' in sesti di un colpo di lanciarazzi:
## lanciarazzi/bazooka 1, fucili (a pompa e al plasma) 1/2, pistole (anche laser) 1/3
const TEMPORAL_WEAPONS := {"rocket": "bazooka", "shotgun": "pompa", "plasma": "fucileplasma", "pistol": "pistola", "laserpistol": "laserpistol"}
const TEMPORAL_DAMAGE := {"rocket": 6, "shotgun": 3, "plasma": 3, "pistol": 2, "laserpistol": 2}
const TEMPORAL_FULL_HIT := 6
var side_scroll_ufo_damage := 0          # in sesti; side_scroll_ufo_hits sono i colpi "pieni" equivalenti
const TEMPORAL_SHOT_LIFE := 2.2
const TEMPORAL_UFO_HIT_RADIUS := 4.1
const TEMPORAL_UFO_HIT_FLAT := 2.4       # l'ufo e' un disco: in verticale conta di meno
var side_scroll_shots_left := 0
var side_scroll_flight := 0.0            # quanto volteggia l'ufo (0 = fermo al centro)
var side_scroll_flight_phase := 0.0
var side_scroll_aim_fx: UfoAimFx = null
var side_scroll_suspended_nodes: Array = []
var temporal_clearing_restart_pending := false
var temporal_clearing_restart_area := ""
var temporal_clearing_restart_position := Vector2.ZERO
const TEMPORAL_UFO_HITS_TO_ESCAPE := 8
const TEMPORAL_UFO_ESCAPE_DURATION := 2.8
const TEMPORAL_CLEARING_RESTART_RADIUS := 64.0
const TEMPORAL_MATERIALIZE_DURATION := 0.85
const TEMPORAL_DROP_BELOW_UFO := 2.4
const TEMPORAL_LASER_FIRST_DELAY := 5.0
const TEMPORAL_LASER_COOLDOWN := 7.0
const TEMPORAL_LASER_CHARGE_DURATION := 0.75
const TEMPORAL_LASER_DURATION := 2.5
const TEMPORAL_LASER_TRACK_SPEED := 4.0
const TEMPORAL_LASER_DAMAGE_INTERVAL := 0.55
const TEMPORAL_EXPLOSIVE_KINDS := ["tostapane", "frullatore", "batteria", "aspirapolvere", "phon", "energy", "drone", "mina"]
const TEMPORAL_DROP_KINDS := [
	"tostapane", "racchetta", "ombrello", "pentola", "mazza", "frullatore",
	"batteria", "cuscino", "lampadario", "aspirapolvere", "mattarello", "padella",
	"ferrostiro", "phon", "chitarra", "asta_selfie", "candeliere", "casco_moto",
	"giubbotto", "stivali", "skateboard", "secchio", "caffe", "energy",
	"drone", "golem", "mina", "fumo", "greco", "siringa",
]
var critters: Array = []
var villagers: Array = []
var day_t := 0.3
const DAY_LEN := 600.0
var weather := ""
var weather_t := 15.0
var dry_until := 0             # fino a questo istante (ms) il cielo resta asciutto: lo chiede chi gioca la bolla
var weather_forced := false      # scelto dal menu debug: dura quanto weather_t, in qualunque bioma
var rain_fx: CPUParticles2D
var snow_fx: CPUParticles2D
var cur_bio := -1
var amb_target := Color(0.3, 0.25, 0.4)
var elder_i := 0
var tf := 0
var world_ready := false            # il mondo aperto e' popolato: i blocchi si possono completare


## una volta sola: la cartella dei dati si chiamava col nome vecchio del gioco; se quella di Temporama non ha ancora
## salvataggio e impostazioni, ci si copiano i file (non le cache) da li', che resta intatta
func _porta_dati_vecchi() -> void:
	var nuova := OS.get_user_data_dir()
	if FileAccess.file_exists(nuova.path_join("crypt_save.json")) or FileAccess.file_exists(nuova.path_join("settings.cfg")):
		return
	var vecchia := nuova.get_base_dir().path_join("Crypt of Embers")
	var d := DirAccess.open(vecchia)
	if d == null:
		return
	for f in d.get_files():
		DirAccess.copy_absolute(vecchia.path_join(f), nuova.path_join(f))


func _ready() -> void:
	_porta_dati_vecchi()
	Loc.initialize()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--trattofoto="):
			var tp: Node = load("res://scripts/tratto_prova.gd").new()
			tp.gm = self
			tp.nome = a.substr(13)
			add_child(tp)
	if OS.get_cmdline_user_args().has("--selftest"):
		auto_doors = false      # la prova si sposta da sola e non deve entrare nelle case
	if OS.get_cmdline_user_args().has("--sequencetest"):
		StoryTest.run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--balancetest"):
		BalanceTest.run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--siderun"):
		SideTest.run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--missiontest"):
		MissionTest.run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--clocktest"):
		ClockTest.run.call_deferred(self)

	if OS.get_cmdline_user_args().has("--buferetest"):
		BufereTest.run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--vistatest"):
		VistaTest.run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--necrotest"):
		NecroTest.run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--ufourti"):
		UfoUrtiTest.run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--castellotest"):
		CastelloTest.run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--maloratest"):
		MaloraTest.run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--vocetest") or OS.get_cmdline_user_args().has("--voce"):
		VoceTest.run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--passaggitest"):
		load("res://scripts/passaggi_test.gd").run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--scrittetest"):
		load("res://scripts/scritte_test.gd").run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--scontrotest"):
		load("res://scripts/scontro_test.gd").run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--sorpresatest"):
		SorpreseTest.run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--kittest"):
		DebugKitTest.run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--cineconfronto"):
		load("res://scripts/cine_confronto.gd").run.call_deferred(self)
	if Array(OS.get_cmdline_user_args()).any(func(x: String) -> bool: return x.begins_with("--finaliprova=")):
		load("res://scripts/finali_prova.gd").run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--materiaprova"):
		load("res://scripts/materia_prova.gd").run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--menuveri"):
		load("res://scripts/menu_veri_test.gd").run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--debitotest"):
		DebitoTest.run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--debitonottetest"):
		NightDebtTest.run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--reazionitest"):
		ReazioniTest.run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--canealleatotest"):
		CaneAlleatoTest.run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--cosatest") or OS.get_cmdline_user_args().has("--cosa"):
		CosaTest.run.call_deferred(self)
	if Array(OS.get_cmdline_user_args()).any(func(x: String) -> bool: return x.begins_with("--bilancia=")):
		load("res://scripts/bilancia_test.gd").run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--colpotest") or OS.get_cmdline_user_args().has("--colpo"):
		ForgeColpoTest.run.call_deferred(self)

	if OS.get_cmdline_user_args().has("--consiglitest"):
		ConsigliTest.run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--menutest"):
		MenuTest.run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--sigillotest"):
		SealTest.run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--furtivotest") or OS.get_cmdline_user_args().has("--furtivo"):
		StealthTest.run.call_deferred(self)

	if OS.get_cmdline_user_args().has("--internitest"):
		InterniTest.run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--piazzale"):
		PiazzalePedaggio.gioca.call_deferred(self)
	if OS.get_cmdline_user_args().has("--piazzaletest"):
		PiazzalePedaggio.prova.call_deferred(self)
	if OS.get_cmdline_user_args().has("--paesetest"):
		PaeseTest.run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--tuonotest"):
		TuonoTest.run.call_deferred(self)

	if OS.get_cmdline_user_args().has("--svoltatest"):
		SvoltaTest.run.call_deferred(self)

	if OS.get_cmdline_user_args().has("--attitest"):
		CampaignTest.run.call_deferred(self)

	if OS.get_cmdline_user_args().has("--cuoretest"):
		CargoTest.run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--ruotatest"):
		WheelTest.run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--inseguimentotest"):
		ChaseTest.run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--ritualelook"):
		RitualTest.run_looks.call_deferred(self)
	if OS.get_cmdline_user_args().has("--ritualetest"):
		RitualTest.run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--sognotest"):
		DreamTest.run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--lucitest"):
		load("res://scripts/luci_test.gd").run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--canetest"):
		load("res://scripts/cane_test.gd").run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--cutscenebake"):
		load("res://scripts/cutscene_bake.gd").run.call_deferred(self)

	if OS.get_cmdline_user_args().has("--meteotest"):
		WeatherTest.run.call_deferred(self)

	if OS.get_cmdline_user_args().has("--scalatatest"):
		ClimbTest.run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--taglietest"):
		load("res://scripts/taglie_test.gd").run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--magietest"):
		load("res://scripts/magie_test.gd").run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--rotturetest"):
		load("res://scripts/rotture_test.gd").run.call_deferred(self)
	for sonda_arg in OS.get_cmdline_user_args():
		if sonda_arg.begins_with("--cinesonda="):
			load("res://scripts/cine_sonda.gd").run.call_deferred(self, sonda_arg.substr(12))
	if OS.get_cmdline_user_args().has("--esattore") or OS.get_cmdline_user_args().has("--esattorefila"):
		load("res://scripts/esattore_prova.gd").run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--rampinofoto"):
		load("res://scripts/rampino_foto.gd").run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--campanatest"):
		load("res://scripts/campana_test.gd").run.call_deferred(self)
	for promo_arg in OS.get_cmdline_user_args():
		if promo_arg.begins_with("--promoclip="):
			load("res://scripts/promo_clip.gd").run.call_deferred(self, promo_arg.substr(12))
		if promo_arg.begins_with("--promoregia="):
			load("res://scripts/promo_regia.gd").run.call_deferred(self, promo_arg.substr(13))
		if promo_arg.begins_with("--promofoto="):
			load("res://scripts/promo_foto.gd").run.call_deferred(self, promo_arg.substr(12))
	for a_film: String in OS.get_cmdline_user_args():
		if a_film.begins_with("--bossfilm="):
			load("res://scripts/boss_film.gd").run.call_deferred(self, a_film.trim_prefix("--bossfilm="))
		elif a_film == "--tempotest":
			load("res://scripts/tempo_test.gd").run.call_deferred(self)
	if OS.get_cmdline_user_args().has("--campanaroshot"):
		var boss_preview = load("res://scripts/climb_boss_preview.gd")
		boss_preview.run.call_deferred(self)
	Game.setup_input()
	Keybinds.init()
	if OS.get_cmdline_user_args().size() == 0:
		load_settings()
		# VR scelta nelle impostazioni: OpenXR si accende solo all'avvio del motore, quindi ci si rilancia una volta
		if bool(settings.get("vr", false)) and not vr_in_corso() and not OS.has_feature("mobile") and not OS.has_feature("editor"):
			vr_riavvia()
			return
	if vr_in_corso() or OS.get_cmdline_user_args().has("--vrprova"):
		OPTIONS = VOCI_OPZIONI.duplicate()
		add_child(load("res://scripts/vr_modo.gd").new())     # VR: visore, pannello con titolo e menu, diorama
	if is_demo() and not lingua_scelta:      # la demo si presenta in inglese; dalle impostazioni si cambia
		settings["language"] = Loc.EN
	Loc.set_language(str(settings.get("language", Loc.IT)))
	if OS.has_feature("mobile") and not FileAccess.file_exists("user://settings.cfg"):
		settings["auto_fire"] = true   # col touch il fuoco automatico e' molto piu' comodo
	if OS.get_cmdline_user_args().has("--w3d"):
		get_tree().change_scene_to_file.call_deferred("res://scenes/w3d.tscn")
		return
	toggle_skin.call_deferred()      # il gioco e' solo 3D
	randomize()
	world_seed = new_seed()
	pop_salt = randi()
	last_ms = Time.get_ticks_msec()
	sfx_node = Sfx.new()
	add_child(sfx_node)
	apply_settings()
	cm = CanvasModulate.new()
	cm.color = Color(0.2, 0.18, 0.3)
	add_child(cm)
	var fgl := CanvasLayer.new()
	fgl.layer = 1
	add_child(fgl)
	setup_weather()
	fog_rect = ColorRect.new()
	fog_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fog_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fsh := Shader.new()
	fsh.code = """shader_type canvas_item;
uniform vec2 cam = vec2(0.0);
uniform float zoom = 1.0;
uniform float dens = 0.3;
uniform vec3 tint = vec3(0.55, 0.6, 0.72);
float h21(vec2 p){ p = mod(p, 61.0); return fract(sin(dot(p, vec2(12.9898, 78.233))) * 4375.5453); }
float vn(vec2 p){ vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
  return mix(mix(h21(i), h21(i + vec2(1,0)), f.x), mix(h21(i + vec2(0,1)), h21(i + vec2(1,1)), f.x), f.y); }
void fragment(){
  vec2 w = cam + (UV - 0.5) * vec2(480.0, 270.0) / zoom;
  vec2 q = w / 150.0;
  float n = vn(q + vec2(TIME * 0.035, TIME * 0.012)) * 0.55 + vn(q * 2.3 - vec2(TIME * 0.05, -TIME * 0.02)) * 0.3 + vn(q * 5.0 + vec2(TIME * 0.02)) * 0.15;
  float a = smoothstep(0.38, 0.85, n) * dens;
  COLOR = vec4(tint, a);
}"""
	fog_mat = ShaderMaterial.new()
	fog_mat.shader = fsh
	fog_rect.material = fog_mat
	fgl.add_child(fog_rect)
	ents = Node2D.new()
	ents.y_sort_enabled = true
	add_child(ents)
	fx = Node2D.new()
	fx.z_index = 20
	add_child(fx)
	player = Player.new()
	player.setup(self)
	ents.add_child(player)
	build_ui()
	testing = OS.get_cmdline_user_args().size() > 0
	run_mode = OS.get_cmdline_user_args().has("--run")
	NightDebt.reset()
	load_meta()
	if not testing or TitoloTest.attiva():
		title_save = load_save() if has_save() else {}
		state = "title"
		if TitoloTest.attiva():
			TitoloTest.giro(self)
		return
	start_game({}, "negromante")
	if OS.get_cmdline_user_args().has("--zoom"):
		player.zmode = 1
		player.cam.zoom = Vector2(0.55, 0.55)
	if OS.get_cmdline_user_args().has("--bridge"):
		for i in bridge.size():
			if bridge[i] == 1 and i % 7 == 0:
				player.position = cell_pos(Vector2i(i % Game.MW, i / Game.MW))
				break
	if OS.get_cmdline_user_args().has("--door"):
		for pr in props:
			if pr.kind == "door" and pr.dest.begins_with("int|house"):
				player.position = pr.position + Vector2(8, 40)
				break
	say("LA VALLE DI CENERE")


# ------------------------------------------------------------------ salvataggio e nuovo ciclo
func has_save() -> bool:
	if is_demo():
		return false       # la demo parte sempre da zero e non tocca la partita del gioco completo (stessa cartella dati)
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text()) if f != null else null
	f = null
	if d is Dictionary and int(d.get("v", 1)) < 3:
		# il mondo e' stato ridisegnato: il vecchio salvataggio non e' piu' compatibile, lo conserviamo
		DirAccess.rename_absolute(SAVE_PATH, SAVE_PATH.replace(".json", "_v1.json"))
		return false
	return not (d is Dictionary) or _started(int(d.get("cycle", 0)), d.get("persist", {}))


## una partita conta come iniziata dopo mezzo minuto di gioco: aprire e richiudere non lascia un "CONTINUA"
func _started(giro: int, dati: Dictionary) -> bool:
	return giro > 0 or float(dati.get("play_t", MIN_PLAYED)) >= MIN_PLAYED


## voci della schermata principale, nell'ordine in cui si vedono
func title_options() -> Array:
	if run_mode:
		return ["NUOVA PARTITA", "IMPOSTAZIONI", "ESCI"]
	var voci := ["NUOVA PARTITA", "IMPOSTAZIONI", "ESCI"]
	if not title_save.is_empty():
		voci.push_front("CONTINUA")
	if not is_demo():
		voci.insert(voci.size() - 2, "NIGHT OF THE LIVING DEBT")
	return voci


func load_save() -> Dictionary:
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}


func save_game() -> void:
	if run_mode or testing or debug_prova or mission_test_active or area == "" or player == null or last_fire.is_empty() or is_demo() or not _started(cycle, persist):
		return
	var lc: Vector2i = last_fire["cell"]
	var d := {"v": 3, "seed": world_seed, "pop": pop_salt, "cycle": cycle, "guardians": guardians, "pages": pages_found, "elder": elder_i,
		"last_fire": {"area": last_fire["area"], "cell": [lc.x, lc.y]}, "persist": persist,
		"player": {"lv": player.lv, "souls": player.souls, "rk": player.rk, "attr": player.attr, "kills": player.kills},
		"cls": player.cls, "wslots": player.wslots, "wcur": player.wcur, "spells": player.spells, "known": player.known, "relics": player.relics, "mats": player.mats, "items": player.items, "armor": player.armor, "brews": player.brews, "bag": player.bag, "belt": player.belt, "relic_eq": player.relic_eq,
		"spirits": player.spirits.filter(func(s): return float(s.get("t", 0.0)) <= 0.0),
		"chrono": {"e": player.chrono, "pity": player.pity, "tech": Chrono.tech, "played": Chrono.played, "junk": Chrono.owned}}
	var ws: PackedByteArray = world_seen()
	if ws.size() == WORLD_W * WORLD_H:
		d["seen"] = Marshalls.raw_to_base64(ws.compress(FileAccess.COMPRESSION_DEFLATE))
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d))


## legge l'esplorazione salvata (base64 compresso); viene applicata quando il mondo viene costruito
func load_seen(d: Dictionary) -> void:
	seen_load = PackedByteArray()
	if d.has("seen"):
		var raw: PackedByteArray = Marshalls.base64_to_raw(str(d["seen"]))
		var dec: PackedByteArray = raw.decompress(WORLD_W * WORLD_H, FileAccess.COMPRESSION_DEFLATE)
		if dec.size() == WORLD_W * WORLD_H:
			seen_load = dec


func load_meta() -> void:
	var f := FileAccess.open("user://meta.json", FileAccess.READ)
	if f == null:
		return
	var d = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		for k in meta.keys():
			if d.has(k):
				meta[k] = d[k]


func save_meta() -> void:
	if testing or debug_prova:
		return
	var f := FileAccess.open("user://meta.json", FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(meta))


func start_run(cls_id: String) -> void:
	world_seed = new_seed()
	pop_salt = randi()
	persist = {"fires": {}, "opened": {}, "broken": {}, "bosses": {}, "w3d_hp": {}}
	cut_idx_n = -1
	guardians = 0
	pages_found = 0
	cycle = 0
	stain_data = {}
	player.rk = {}
	player.attr = {}
	player.armor = {}
	player.brews = {}
	player.relics = {}
	Chrono.reset()
	player.chrono = 60.0
	player.pity = 0
	player.veh = {}
	player.lv = 1
	player.souls = 0
	player.kills = 0
	player.set_class(cls_id)
	player.run_w = {str(RunW.START.get(cls_id, "lame")): 1}
	player.spirits = []
	player.rw_t = {}
	run_t = 0.0
	run_stage = 0
	run_revives = 1
	run_acc = 0.0
	run_boss_alive = false
	run_souls_total = 0
	run_elite_t = 90.0
	player.apply_stats()
	player.hp = player.max_hp
	player.st = player.max_st
	player.flasks = player.max_flasks
	build_area("world")
	var sc: Vector2i = SEEDS[1]
	player.position = cell_pos(free_near(sc + Vector2i(9, 6)))
	last_fire = {"area": "world", "cell": sc + Vector2i(3, 0)}
	player.cam.reset_smoothing()
	state = "story"
	say("LA VALLE DI VESPRA")
	if NightDebt.active:
		NightDebt.prepara(self)


func run_need(lv: int) -> int:
	return int(90.0 + 62.0 * lv + 5.0 * lv * lv)


func add_ring(pos: Vector2, r: float, col: Color) -> void:
	var l := Line2D.new()
	l.width = 2.0
	l.default_color = col
	var pts := PackedVector2Array()
	for i in 33:
		pts.append(Vector2.from_angle(TAU * i / 32.0) * r)
	l.points = pts
	l.position = pos
	l.scale = Vector2(0.25, 0.25)
	fx.add_child(l)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "scale", Vector2.ONE, 0.35)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.chain().tween_callback(l.queue_free)


# ---------------------------------------------------------------- anime legate
var spirit_nodes: Array = []


func drop_shard(pos: Vector2, kind: String) -> void:
	if not Spirit.DATA.has(kind):
		return
	drop_loot(pos + Vector2(randf_range(-6, 6), randf_range(2, 8)), {"k": "shard", "id": kind})


func bind_spirit(kind: String) -> void:
	var found := false
	for s in player.spirits:
		if s["k"] == kind:
			s["lv"] = mini(5, int(s["lv"]) + 1)
			found = true
			say("SPIRITO POTENZIATO: %s  (liv %d)" % [Spirit.DATA[kind]["n"], int(s["lv"])])
	if not found:
		if player.spirits.size() >= 4:
			var wi := 0
			for i in player.spirits.size():
				if int(player.spirits[i]["lv"]) < int(player.spirits[wi]["lv"]):
					wi = i
			player.spirits.remove_at(wi)
		player.spirits.append({"k": kind, "lv": 1})
		say("SPIRITO LEGATO: %s" % Spirit.DATA[kind]["n"] if run_mode else "SPIRITO LEGATO: %s. SCEGLILO CON %s, EVOCALO CON %s (UNA VOLTA SOLA)" % [Spirit.DATA[kind]["n"],
				cmd("item_next"), cmd("item_use")])
	snd("level")
	burst(player.position, Color(0.5, 0.95, 1.0), 24, 60.0, 0.6)
	sync_spirits()


func sync_spirits() -> void:
	for n in spirit_nodes:
		if is_instance_valid(n):
			n.queue_free()
	spirit_nodes.clear()
	# in giro ci sono solo quelle evocate (nella modalita' orda restano sempre accanto)
	var out: Array = player.spirits.filter(func(s): return run_mode or float(s.get("t", 0.0)) > 0.0)
	var cnt: int = out.size()
	for i in cnt:
		var sp := Spirit.new()
		sp.setup(self, str(out[i]["k"]), int(out[i]["lv"]))
		sp.idx = i
		sp.count = cnt
		sp.position = player.position
		ents.add_child(sp)
		spirit_nodes.append(sp)


## schivata perfetta: rotolare nell'istante del colpo rallenta il tempo e scatena una risposta
func riposta() -> void:
	player.riposta_cd = 2.2
	hitstop(0.5)
	player.hp = minf(player.max_hp, player.hp + player.max_hp * 0.05)
	player.mana = minf(player.max_mana, player.mana + 12.0)
	popup(player.position + Vector2(0, -22), "RIPOSTA!", Color(1.0, 0.85, 0.4))
	add_ring(player.position, 58.0, Color(1.0, 0.85, 0.4))
	snd("level")
	shake(3.0)
	for e in enemies.duplicate():
		if e.awake and e.position.distance_squared_to(player.position) < 3600.0:
			e.hurt(player.bd() * 1.8, (e.position - player.position).normalized(), 170.0, false)
			player.on_hit(e, player.bd() * 1.8, {})
	for s in spirit_nodes:
		if is_instance_valid(s):
			s.cd = 0.0


func run_boss_time() -> float:
	return RUN_BOSS_T[mini(run_stage, RUN_BOSS_T.size() - 1)]


func run_roll() -> Array:
	var pool_w: Array = []
	var pool_u: Array = []
	for w in RunW.LIST:
		var lv: int = int(player.run_w.get(w["id"], 0))
		if lv < int(w["max"]):
			pool_w.append({"id": "w_" + str(w["id"]), "wid": w["id"], "kind": "w", "rank": lv + 1, "max": w["max"],
				"n": ("NUOVA ARMA: " if lv == 0 else "") + str(w["n"]), "d": w["d"] if lv == 0 else w["up"]})
	for u in Upgrades.LIST:
		if int(player.rk.get(u["id"], 0)) < int(u["max"]):
			pool_u.append({"id": u["id"], "kind": "u", "rank": int(player.rk.get(u["id"], 0)) + 1, "max": u["max"], "n": u["n"], "d": u["d"]})
	pool_w.shuffle()
	pool_u.shuffle()
	var out: Array = []
	if not pool_w.is_empty():
		out.append(pool_w.pop_back())
	var rest_pool: Array = pool_w + pool_u
	rest_pool.shuffle()
	while out.size() < 3 and not rest_pool.is_empty():
		out.append(rest_pool.pop_back())
	out.shuffle()
	return out


func pick_rank(u: Dictionary) -> int:
	return int(u.get("rank", 1))


func run_apply_pick(u: Dictionary) -> void:
	if u["kind"] == "w":
		player.run_w[u["wid"]] = int(player.run_w.get(u["wid"], 0)) + 1
	else:
		player.rk[u["id"]] = player.r(u["id"]) + 1
	player.apply_stats()
	player.hp = minf(player.max_hp, player.hp + player.max_hp * 0.3)
	player.flasks = player.max_flasks


func run_spawn_pos(dmin: float, dmax: float) -> Vector2:
	for k in 10:
		var pos: Vector2 = player.position + Vector2.from_angle(randf() * TAU) * randf_range(dmin, dmax)
		var c := Vector2i(floori(pos.x / Game.TS), floori(pos.y / Game.TS))
		if inb(c) and is_floor(c) and not block.has(c):
			return pos
	return Vector2(-1, -1)


func run_update(real: float) -> void:
	if NightDebt.active:
		NightDebt.tick(self, real)
		return
	run_t += real
	# livello: le anime sono esperienza
	var need := run_need(player.lv)
	if player.souls >= need and state == "play":
		player.souls -= need
		player.lv += 1
		picks = run_roll()
		if not picks.is_empty():
			pick_sel = 0
			snd("level")
			state = "pick"
		return
	# regista: ondate sempre piu' fitte
	var alive := enemies.size()
	var cap := mini(150, 28 + int(run_t / 9.0))
	run_acc += real
	var interval := maxf(0.45, 1.2 - run_t / 900.0)
	if run_acc >= interval and alive < cap:
		run_acc = 0.0
		var bi: int = biome[idx(Vector2i(floori(player.position.x / Game.TS), floori(player.position.y / Game.TS)))]
		var b: Dictionary = Game.BIO[bi]
		var pool: Array = b["pool"]
		var g := 1 + int(run_t / 100.0) + (1 if randf() < 0.35 else 0)
		g = mini(g, 9)
		var kind: String = pool[randi() % pool.size()]
		var mult := (1.0 + run_t / 420.0 + run_stage * 0.3) * (1.0 + int(b["tier"]) * 0.06)
		for i in g:
			var pos := run_spawn_pos(170.0, 240.0)
			if pos.x < 0.0:
				continue
			var kk: String = kind if (kind == "rat" or randf() < 0.6) else pool[randi() % pool.size()]
			var e := spawn_enemy(kk, pos, mult, randf() < 0.04, b["tint"])
			e.dmg *= 1.0 + run_t / 1100.0 + run_stage * 0.2
			e.awake = true
			e.set_process(true)
	# campioni: speciali con attacchi propri
	run_elite_t -= real
	if run_elite_t <= 0.0 and run_t > 120.0:
		run_elite_t = maxf(35.0, 90.0 - run_t / 40.0)
		var bi2: int = biome[idx(Vector2i(floori(player.position.x / Game.TS), floori(player.position.y / Game.TS)))]
		var cp: Array = CHAMP_POOL[bi2]
		var pos2 := run_spawn_pos(190.0, 250.0)
		if not cp.is_empty() and pos2.x >= 0.0:
			var ec := spawn_enemy(cp[randi() % cp.size()], pos2, (1.0 + run_t / 600.0 + run_stage * 0.3) * 1.2, false, Color.WHITE)
			ec.awake = true
			ec.set_process(true)
			say("UN CAMPIONE SI AVVICINA")
	# custode di fine tappa
	if not run_boss_alive and run_t >= run_boss_time() and run_stage < RUN_BOSSES.size():
		var bp := run_spawn_pos(150.0, 200.0)
		if bp.x >= 0.0:
			var bk: String = RUN_BOSSES[run_stage]
			var be := spawn_enemy(bk, bp, 1.0 + run_stage * 0.35, false, Color.WHITE)
			be.awake = true
			be.set_process(true)
			run_boss_alive = true
			say("UN CUSTODE SI RISVEGLIA!")
			snd("roar")
			shake(6.0)
	# nemici troppo lontani: rimossi per tenere il gioco fluido
	if Engine.get_process_frames() % 30 == 0:
		for e in enemies.duplicate():
			if not e.is_boss and not e.champ and not e.has_meta("sorvegliante") and e.position.distance_squared_to(player.position) > 160000.0:
				enemies.erase(e)
				e.queue_free()


func end_run(win: bool) -> void:
	if state == "results":
		return
	Engine.time_scale = 1.0
	var ceneri := int(run_souls_total / 8.0) + int(player.kills / 12.0) + run_stage * 60 + (400 if win else 0)
	meta["ceneri"] = int(meta["ceneri"]) + ceneri
	meta["runs"] = int(meta["runs"]) + 1
	meta["best"] = maxf(float(meta["best"]), run_t)
	if win:
		meta["wins"] = int(meta["wins"]) + 1
	save_meta()
	run_result = {"win": win, "t": run_t, "kills": player.kills, "lv": player.lv, "souls": run_souls_total, "ceneri": ceneri, "stage": run_stage}
	state = "results"


## in gioco si completano subito solo i blocchi attorno al punto di comparsa. Le prove da riga di comando vogliono il
## mondo come prima (--lazy le fa girare come il gioco), e la modalita' corsa azzera i nemici dopo il completamento.
func defer_far_chunks() -> bool:
	return not run_mode and (not testing or OS.get_cmdline_user_args().has("--lazy"))


## le prove da riga di comando saltano la schermata: devono restare sincrone
func loading_enabled() -> bool:
	return not testing


## il cartello di una nuova fase della storia: dal gioco al nero, il titolo, e si torna a giocare
func show_phase(n: int) -> void:
	state = "fade"
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.6)
	await tw.finished
	fade.color.a = 0.0      # il velo sta sopra l'HUD e coprirebbe il titolo
	phase = n
	await begin_loading(true)
	await end_loading("play")


## mostra la schermata e aspetta che sia disegnata, prima di un lavoro che blocca il gioco
func begin_loading(with_title := false) -> void:
	loading_title = with_title
	state = "loading"
	loading_since = Time.get_ticks_msec()
	await get_tree().process_frame
	await get_tree().process_frame


## completa il tempo minimo, poi passa dal titolo al gioco con una dissolvenza in nero
func end_loading(next_state: String) -> void:
	var left := LOADING_MIN_MS - (Time.get_ticks_msec() - loading_since)
	if left > 0:
		await get_tree().create_timer(left / 1000.0, true, false, true).timeout
	var out := create_tween()
	out.tween_property(fade, "color:a", 1.0, 0.4)
	await out.finished
	PaeseVivo.prepara(self)      # dietro il nero: ognuno al suo posto
	state = next_state
	create_tween().tween_property(fade, "color:a", 0.0, 0.6)


func start_game(ld: Dictionary, cls_id := "negromante") -> void:
	if loading_enabled():
		await begin_loading()
	drop_world_cache()
	if run_mode:
		start_run(cls_id)
		if NightDebt.active and loading_enabled():      # la notte comincia a mondo costruito, non durante il caricamento
			state = "loading"
			await end_loading("play")
		return
	if ld.is_empty():
		world_seed = new_seed()
		pop_salt = randi()
		player.rk = {}
		player.attr = {}
		player.armor = {}
		player.brews = {}
		player.relics = {}
		player.mats = {}
		player.items = {}
		player.lv = 1
		player.souls = 0
		player.kills = 0
		player.set_class(cls_id)
	else:
		player.set_class(str(ld.get("cls", "cavaliere")))
		world_seed = int(ld["seed"])
		if int(edits_data().get("seed", 0)) > 0:
			world_seed = int(edits_data()["seed"])  # mondo fisso: il seme dell'editor vale anche per i salvataggi
		if int(edits_data().get("seed", 0)) > 0:
			world_seed = int(edits_data()["seed"])  # mondo fisso: il seme dell'editor vale anche per i salvataggi
		pop_salt = int(ld.get("pop", 0))
		cycle = int(ld.get("cycle", 0))
		guardians = int(ld.get("guardians", 0))
		pages_found = int(ld.get("pages", 0))
		elder_i = int(ld.get("elder", 0))
		var ps: Dictionary = ld["persist"]
		for k in ["fires", "opened", "broken", "bosses", "npc", "quests", "bestiary", "w3d_hp"]:
			if not ps.has(k):
				ps[k] = {}
		persist = ps
		load_seen(ld)
		cut_idx_n = -1
		var pd: Dictionary = ld["player"]
		player.lv = int(pd["lv"])
		player.souls = int(pd["souls"])
		player.kills = int(pd["kills"])
		player.rk = {}
		player.attr = {}
		player.armor = {}
		player.brews = {}
		for k in pd["rk"]:
			player.rk[k] = int(pd["rk"][k])
		if pd.has("attr"):
			for k in pd["attr"]:
				player.attr[k] = int(pd["attr"][k])
		player.mats = {}
		if ld.has("mats"):
			for mk2 in ld["mats"]:
				player.mats[str(mk2)] = int(ld["mats"][mk2])
		player.items = {}
		if ld.has("items"):
			for ik in ld["items"]:
				player.items[str(ik)] = int(ld["items"][ik])
		player.armor = {}
		if ld.has("armor"):
			for sk in ld["armor"]:
				var pc: Dictionary = ld["armor"][sk]
				var st := {}
				for k in pc["st"]:
					st[str(k)] = float(pc["st"][k])
				player.armor[str(sk)] = Rpg.clean_piece(pc)
		player.brews = {}
		if ld.has("brews"):
			for bk in ld["brews"]:
				player.brews[str(bk)] = ld["brews"][bk]
		player.bag = []
		if ld.has("bag"):
			for be in ld["bag"]:
				if str(be["k"]) == "w":
					player.bag.append({"k": "w", "w": Rpg.clean(be["w"])})
				elif str(be["k"]) == "a":
					player.bag.append({"k": "a", "a": Rpg.clean_piece(be["a"])})
		player.item_sel = 0
		player.spirits = []
		for s in ld.get("spirits", []):
			if Spirit.DATA.has(str(s["k"])):
				player.spirits.append({"k": str(s["k"]), "lv": int(s["lv"])})
		Chrono.reset()
		player.chrono = 60.0
		player.pity = 0
		player.veh = {}
		if ld.has("chrono"):
			var cd: Dictionary = ld["chrono"]
			player.chrono = float(cd.get("e", 60.0))
			player.pity = int(cd.get("pity", 0))
			Chrono.tech = float(cd.get("tech", 0.0))
			Chrono.played = float(cd.get("played", 0.0))
			for jk in cd.get("junk", {}):
				if Chrono.JUNK.has(str(jk)):
					Chrono.owned[str(jk)] = int(cd["junk"][jk])
		player.relics = {}
		if ld.has("relics"):
			for k in ld["relics"]:
				player.relics[str(k)] = int(ld["relics"][k])
		player.relic_eq = []
		if ld.has("relic_eq"):
			for k in ld["relic_eq"]:
				player.relic_eq.append(str(k))
		else:   # salvataggi vecchi: indossa le prime reliquie possedute
			for k in player.relics:
				if player.relic_eq.size() < player.RELIC_MAX:
					player.relic_eq.append(str(k))
		player.belt = []
		if ld.has("belt"):
			for k in ld["belt"]:
				player.belt.append(str(k))
		else:
			for k in player.items:
				if player.belt.size() < player.BELT_MAX:
					player.belt.append(str(k))
		if ld.has("wslots"):
			player.wslots = [null, null]
			for i in 2:
				var wv = ld["wslots"][i]
				player.wslots[i] = Rpg.clean(wv) if wv != null else null
			player.wcur = int(ld.get("wcur", 0))
			player.spells = [str(ld["spells"][0]), str(ld["spells"][1]), str(ld["spells"][2]) if (ld["spells"] as Array).size() > 2 else ""]
			player.known = []
			for sp in ld["known"]:
				player.known.append(str(sp))
			player.ensure_slot3()
		player.apply_stats()
		player.hp = player.max_hp
		player.st = player.max_st
		player.flasks = player.max_flasks
	var d0_start: bool = ld.is_empty() and (not testing or OS.get_cmdline_user_args().has("--startd0") or VoceTest.attiva())   # nuova partita: si parte nelle segrete
	if d0_start:
		var prova_area := "d0" if testing and not VoceTest.attiva() else Voce.AREA      # si comincia con «La voce eri tu»; le prove vecchie restano nelle Celle
		for ua in OS.get_cmdline_user_args():
			if str(ua).begins_with("--area="):
				prova_area = str(ua).substr(7)      # prova: parte da un'altra area (d1..d7, dF)
		build_area(prova_area)
		player.position = Vector2(center(rooms[0])) * Game.TS + Vector2(8, 36)
		if prova_area == "d0":
			last_fire = prison_start()
		elif prova_area == Voce.AREA:
			last_fire = Voce.inizio()
	else:
		build_area("world")
	if d0_start:
		pass
	elif ld.is_empty():
		player.position = Vector2(SEEDS[0] + Vector2i(0, 4)) * Game.TS + Vector2(8, 8)
	else:
		var lf: Dictionary = ld["last_fire"]
		var c := Vector2i(int(lf["cell"][0]), int(lf["cell"][1]))
		if str(lf["area"]) == "d7":      # partite salvate nella vecchia arena del campanile, che non c'e' piu': si riparte davanti alla torre
			lf["area"] = "world"
			c = free_near((ENTR["d7"] as Vector2i) + Vector2i(0, 9))
		if str(lf["area"]) == Voce.AREA and persist["bosses"].has("boss_jailer"):      # lasciata fra la vittoria e l'uscita
			lf["area"] = "world"
			c = (ENTR["d0"] as Vector2i) + Vector2i(0, 2)
		last_fire = {"area": lf["area"], "cell": c}
		if lf["area"] != "world":
			build_area(lf["area"])
		player.position = cell_pos(c) + Vector2(0, 18)
	if defer_far_chunks():
		ensure_area(player.position, 2)      # l'area d'arrivo; le altre si completano avvicinandosi
	player.cam.reset_smoothing()
	# le Celle cominciano al buio, senza schermate di testo: la storia la racconta il gioco
	var next_state := "story" if d0_start and area != Voce.AREA else "play"
	if loading_enabled():
		await end_loading(next_state)
	else:
		state = next_state
	if area == Voce.AREA:
		msg_t = 0.0
		return
	say("KILGORE T. SI RISVEGLIA" if d0_start else "BENTORNATO")


func new_cycle() -> void:
	drop_world_cache()
	cycle += 1
	persist = {"fires": {}, "opened": {}, "broken": {}, "bosses": {}, "w3d_hp": {}}
	cut_idx_n = -1
	guardians = 0
	pages_found = 0
	stain_data = {}
	elder_i = 0
	Engine.time_scale = 1.0
	world_seed = new_seed()
	pop_salt = randi()
	player.apply_stats()
	player.hp = player.max_hp
	player.st = player.max_st
	player.flasks = player.max_flasks
	build_area("world")
	player.position = Vector2(SEEDS[0] + Vector2i(0, 4)) * Game.TS + Vector2(8, 8)
	if defer_far_chunks():
		ensure_area(player.position, 2)
	player.cam.reset_smoothing()
	state = "play"
	say("CICLO %d: LA VALLE SI E' RIGENERATA" % (cycle + 1))
	save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()
		chiudi_gioco()


## l'uscita di chi gioca, a salvataggio gia' scritto. Il programma si chiude di netto: smontare tutto il mondo dalla partita
## prendeva diversi secondi. (Il crash 0xC0000374 alla chiusura veniva dagli oggetti piazzati mai liberati: w3d.gd, _notification.)
## Le prove automatiche usano get_tree().quit(), che da' il loro codice d'uscita.
func chiudi_gioco() -> void:
	OS.kill(OS.get_process_id())
	get_tree().quit()      # solo se il sistema non lo permette


# ------------------------------------------------------------------ utilita'
func idx(c: Vector2i) -> int:
	return c.y * Game.MW + c.x


func center(r: Rect2i) -> Vector2i:
	return r.position + r.size / 2


func inb(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < Game.MW and c.y < Game.MH


func is_floor(c: Vector2i) -> bool:
	return inb(c) and grid[idx(c)] == 1


func key(c: Vector2i) -> String:
	return "%s:%d,%d" % [area, c.x, c.y]


## i metadati extra di un segnaposto degli arredi (luci, pose): tutto cio' che non e' k, st, os
func _par_meta(n: Node) -> Dictionary:
	var d := {}
	for mk in n.get_meta_list():
		if not (str(mk) in ["k", "st", "os"]):
			d[str(mk)] = n.get_meta(mk)
	return d


func has_carpet(c: Vector2i) -> bool:
	if area == "world" or bool(area_look.get("prigione", false)):      # niente tappeto rosso nella prigione
		return false
	if area.begins_with("int|") and str(dun.get("type", "")) != "chapel":
		return false
	var ri := room_of[idx(c)]
	if ri < 0:
		return false
	var r := rooms[ri]
	return r.size.x >= 9 and (c.x == center(r).x or c.x == center(r).x - 1)


func cell_pos(c: Vector2i) -> Vector2:
	return Vector2(c) * Game.TS + Vector2(8, 8)


# ------------------------------------------------------------------ costruzione aree
func clear_area() -> void:
	for c in ents.get_children():
		if c != player:
			c.queue_free()
	for c in fx.get_children():
		c.queue_free()
	Necro.reset()
	Stealth.reset()
	for n in area_nodes:
		if is_instance_valid(n):
			n.queue_free()
	area_nodes.clear()
	flick.clear()
	critters.clear()
	villagers.clear()
	props.clear()
	enemies.clear()
	spawns.clear()
	block.clear()
	rooms.clear()
	themes.clear()
	boss = null
	boss_kind = ""
	stain = null
	world_ready = false
	reserved.clear()
	tent_cells.clear()
	dest_cells.clear()
	terr_dmg.clear()
	cut_idx_n = -1
	furn.clear()
	landmarks = []
	landmark_cells = {}
	map_doors = []
	main_road_cells = {}
	doors.clear()
	allies.clear()
	StoryBeats.reset_runtime()
	Campaign.reset_runtime()
	Sorprese.reset()
	if player != null:
		player.zmode = 0
	burst_pool = {8: [], 20: [], 48: []}


const WORLD_KEYS := ["grid", "biome", "road", "cobble", "water", "bridge", "outside", "reach", "ovr", "room_of", "gen_chunks",
	"eager_chunks", "gn_nz", "gn_wz", "gn_cz", "spawn_buckets", "spawn_indexed", "props", "enemies", "block", "spawns", "critters",
	"villagers", "arenas", "world_plan", "quest_items", "doors", "reserved", "furn", "flick", "area_nodes", "ents", "world_ready", "mm_img", "mm_tex",
	"seen", "gate_cell", "road_paths", "road_links", "landmarks", "landmark_cells", "trails", "map_doors", "main_road_cells", "road_keep", "deferred_chunks", "passages", "nook_count", "pois", "poi_buckets", "dest_cells", "terr_dmg", "tent_cells"]


func drop_world_cache() -> void:
	if world_cache.is_empty():
		return
	var n = world_cache.get("ents")
	if n != null and is_instance_valid(n):
		n.queue_free()
	world_cache = {}


## mette da parte il mondo (invisibile e fermo) per entrare in un edificio o in un dungeon
func stash_world() -> void:
	world_cache = {"MW": Game.MW, "MH": Game.MH}
	for k in WORLD_KEYS:
		world_cache[k] = get(k)
	grid = PackedByteArray()
	biome = PackedByteArray()
	road = PackedByteArray()
	cobble = PackedByteArray()
	water = PackedByteArray()
	bridge = PackedByteArray()
	outside = PackedByteArray()
	reach = PackedByteArray()
	ovr = PackedByteArray()
	room_of = PackedInt32Array()
	seen = PackedByteArray()
	gen_chunks = {}
	eager_chunks = []
	spawn_buckets = {}
	spawn_indexed = 0
	props = []
	enemies = []
	block = {}
	spawns = []
	critters = []
	villagers = []
	arenas = []
	quest_items = {}
	pois = []
	poi_buckets = {}
	doors = []
	reserved = {}
	dest_cells = {}
	terr_dmg = {}
	tent_cells = []
	furn = []
	flick = []
	area_nodes = []
	mm_img = null
	mm_tex = null
	var old_ents: Node2D = ents
	old_ents.remove_child(player)
	old_ents.visible = false
	old_ents.process_mode = Node.PROCESS_MODE_DISABLED
	world_ready = false
	ents = Node2D.new()
	ents.y_sort_enabled = true
	add_child(ents)
	ents.add_child(player)


func restore_world() -> void:
	var interior_ents: Node2D = ents
	interior_ents.remove_child(player)
	interior_ents.queue_free()
	for k in WORLD_KEYS:
		set(k, world_cache[k])
	Game.MW = int(world_cache["MW"])
	Game.MH = int(world_cache["MH"])
	# chi e' stato tolto mentre si era dentro (le ronde del Sanatorio, furtivo.gd) non torna
	enemies = enemies.filter(func(e): return is_instance_valid(e) and not e.is_queued_for_deletion())
	ents.visible = true
	ents.process_mode = Node.PROCESS_MODE_INHERIT
	ents.add_child(player)
	world_cache = {}


func build_area(a: String) -> void:
	var t0 := Time.get_ticks_msec()
	var prev := area
	area = a
	var restoring: bool = (a == "world" and not world_cache.is_empty())
	if prev == "world" and a != "world" and world_ready and world_cache.is_empty():
		stash_world()
	clear_area()
	if restoring:
		restore_world()
		cur_bio = -1
		make_stain()
		player.set_limits()
		sync_spirits()
		scout = ScoutFx.new()
		scout.main = self
		fx.add_child(scout)
		randomize()
		return
	var sd := world_seed if a == "world" else world_seed * 7 + absi(a.hash()) % 1000
	if a.begins_with("int|"):
		sd = world_seed * 13 + absi(a.hash()) % 100000
	seed(sd)
	cur_bio = -1
	if a == "world":
		gen_world()
		build_tiles_world()
		populate_world()
	elif a.begins_with("int|"):
		dun = interior_def(a)
		if not area_da_scena(a):
			gen_dungeon()
			build_tiles()
			populate_interior()
		amb_target = dun["amb"]
		sfx_node.ambient("dun")
	elif a == ForgeColpo.AREA:
		# il colpo alle Forge (forge_colpo.gd, scena scenes/aree/forge.tscn): tre piani fino al deposito del carburante
		ForgeColpo.genera(self)
		amb_target = dun["amb"]
		sfx_node.ambient("dun")
	elif a == CastelMalora.AREA:
		# Castel Malora (castello.gd, scena scenes/aree/castello.tscn): la missione secondaria «L'ora ferma»
		CastelMalora.genera(self)
		amb_target = dun["amb"]
		sfx_node.ambient("dun")
	elif a == Voce.AREA:
		# l'inizio del gioco, «La voce eri tu» (voce.gd, scena scenes/aree/voce.tscn)
		Voce.genera(self)
		amb_target = dun["amb"]
		sfx_node.ambient("dun")
	elif a == Tempo.AREA:
		# la stanza di prova del tempo (tempo.gd): solo dal menu debug
		Tempo.genera(self)
		amb_target = dun["amb"]
		sfx_node.ambient("dun")
	elif a == CosaBoss.AREA:
		# la conca della Cosa, oltre la frattura delle Caverne (cosa_boss.gd, scena scenes/cosa/arena.tscn)
		CosaBoss.genera(self)
		amb_target = dun["amb"]
		sfx_node.ambient("world")
	elif a == "temporal_clearing":
		# Radura Temporale: arena piatta circolare, niente tilemap complessa
		gen_temporal_clearing()
		amb_target = Color(0.15, 0.12, 0.2)
		sfx_node.ambient("world")
	else:
		dun = DUNS[a]
		if not area_da_scena(a):
			gen_dungeon()
			build_tiles()
			populate_dungeon()
		amb_target = dun["amb"]
		sfx_node.ambient("dun")
	make_stain()
	player.set_limits()
	sync_spirits()
	scout = ScoutFx.new()
	scout.main = self
	fx.add_child(scout)
	init_minimap()
	randomize()
	if testing:
		print("BUILD ", a, " ms=", Time.get_ticks_msec() - t0)


# ------------------------------------------------------------------ MONDO ESTERNO
const POI_NAMES := {
	"farm": "FATTORIA BRUCIATA", "church": "CHIESA ABBANDONATA", "mill": "VECCHIO MULINO", "altar": "ALTARE NEL BOSCO",
	"bandits": "ACCAMPAMENTO DI BRIGANTI", "tower": "TORRE DI GUARDIA", "family": "CIMITERO DI FAMIGLIA", "cave": "COVO DEL CACCIATORE",
	"well": "POZZO MALEDETTO", "ruin": "ROVINE ANTICHE", "hamlet": "VILLAGGIO ABBANDONATO", "mine": "VECCHIA MINIERA",
}
const POI_BY_BIO := [
	["farm", "mill", "bandits", "well", "ruin", "hamlet"],
	["family", "church", "well", "ruin", "tower", "family"],
	["altar", "cave", "bandits", "farm", "tower", "altar"],
	["ruin", "well", "bandits", "hamlet", "altar", "mill"],
	["church", "ruin", "tower", "family", "church", "well"],
	["cave", "tower", "ruin", "altar", "cave", "well"],
	["mine", "ruin", "tower", "bandits", "mine", "well"],
]


func is_outside_xy(x: int, y: int) -> bool:
	var nxc := (x - 480.0) / 538.0
	var nyc := (y - 352.0) / 397.0
	return x < 3 or y < 3 or x >= Game.MW - 3 or y >= Game.MH - 3 or sqrt(nxc * nxc + nyc * nyc) + 0.30 * gn_cz.get_noise_2d(x, y) > 1.0


func poi_ok(c: Vector2i) -> bool:
	if c.x < 30 or c.y < 30 or c.x > Game.MW - 30 or c.y > Game.MH - 30 or is_outside_xy(c.x, c.y):
		return false
	if water[idx(c)] == 1 or ovr[idx(c)] == 2 or road[idx(c)] == 1:
		return false
	for a in 8:
		var q := c + Vector2i(roundi(cos(a * TAU / 8.0) * 12.0), roundi(sin(a * TAU / 8.0) * 12.0))
		if inb(q) and (water[idx(q)] == 1 or is_outside_xy(q.x, q.y)):
			return false
	if not far_from_sites(c, 46.0, 22.0):
		return false
	for po in pois:
		if Vector2(c).distance_to(Vector2(po["cell"])) < 36.0:
			return false
	for big: Dictionary in world_plan.get("large", []):
		if Vector2(c).distance_to(Vector2(big["pos"] as Vector2i)) < float(big["r"]) + 18.0:
			return false
	for graves: Vector2i in world_plan.get("cemeteries", []):
		if Vector2(c).distance_to(Vector2(graves)) < 28.0:
			return false
	return true


## luoghi di interesse: lungo le strade e sparsi nelle zone selvagge (posizioni fisse per ogni seme)
func gen_pois() -> void:
	pois.clear()
	poi_buckets.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed + 4242
	var cands: Array = []
	for ri in road_paths.keys():
		var pth: Array = road_paths[ri]
		var i := rng.randi_range(25, 45)
		while i < pth.size() - 25:
			var p0: Vector2i = pth[i]
			var p1: Vector2i = pth[mini(i + 4, pth.size() - 1)]
			var p2: Vector2i = pth[maxi(i - 4, 0)]
			var dv := Vector2(p1 - p2)
			if dv.length() > 0.1:
				dv = dv.normalized()
				var perp := Vector2(-dv.y, dv.x) * (1.0 if rng.randf() < 0.5 else -1.0)
				cands.append(Vector2i(Vector2(p0) + perp * rng.randf_range(10.0, 24.0)))
			i += rng.randi_range(32, 50)
	for k in 170:
		cands.append(Vector2i(rng.randi_range(40, Game.MW - 40), rng.randi_range(40, Game.MH - 40)))
	for c in cands:
		if pois.size() >= 96:
			break
		if not poi_ok(c):
			continue
		var bi := biome_at(c.x, c.y)
		# un luogo con un nome esiste una volta sola
		var unused := PoiData.templates.filter(func(t): return not pois.any(func(q): return q["n"] == str(t["name"])))
		var tpl: Dictionary = PoiData.pick(unused, bi, rng)
		if tpl.is_empty():
			continue
		var po := {"id": pois.size(), "type": str(tpl["type"]), "tpl": str(tpl["id"]), "cell": c, "n": str(tpl["name"])}
		pois.append(po)
		var key := Vector2i(c.x / CH, c.y / CH)
		if not poi_buckets.has(key):
			poi_buckets[key] = []
		(poi_buckets[key] as Array).append(po)


## Radura Temporale: arena circolare piatta per la modalità UFO
func gen_temporal_clearing() -> void:
	# Reset griglie
	grid.resize(Game.MW * Game.MH)
	grid.fill(0)
	biome.resize(Game.MW * Game.MH)
	biome.fill(0)
	room_of.resize(Game.MW * Game.MH)
	room_of.fill(-1)
	water.resize(Game.MW * Game.MH)
	water.fill(0)
	road.resize(Game.MW * Game.MH)
	road.fill(0)
	cobble.resize(Game.MW * Game.MH)
	cobble.fill(0)
	bridge.resize(Game.MW * Game.MH)
	bridge.fill(0)
	reach.resize(Game.MW * Game.MH)
	reach.fill(0)
	outside.resize(Game.MW * Game.MH)
	outside.fill(0)
	ovr.resize(Game.MW * Game.MH)
	ovr.fill(0)
	block.clear()
	rooms.clear()
	spawns.clear()
	enemies.clear()
	props.clear()
	pickups.clear()
	critters.clear()
	villagers.clear()
	arenas.clear()
	pois.clear()
	poi_buckets.clear()
	doors.clear()
	carved.clear()
	furn.clear()
	tent_cells.clear()
	terr_dmg.clear()
	dest_cells.clear()
	reserved.clear()
	spawn_buckets.clear()
	spawn_indexed = 0
	area_nodes.clear()
	if mm_img != null:
		mm_img = null
	if mm_tex != null:
		mm_tex = null

	# Arena circolare al centro
	var cx: int = Game.MW / 2
	var cy: int = Game.MH / 2
	var radius_cells := int(200.0 / Game.TS)  # ~12-13 celle

	for y in range(cy - radius_cells, cy + radius_cells + 1):
		for x in range(cx - radius_cells, cx + radius_cells + 1):
			var dx := x - cx
			var dy := y - cy
			if dx * dx + dy * dy <= radius_cells * radius_cells:
				var idx := y * Game.MW + x
				grid[idx] = 1
				biome[idx] = 0
				reach[idx] = 1
				outside[idx] = 1


func _hash2(x: int, y: int, s: int = 0) -> float:
	return fposmod(sin(float(x) * 12.9898 + float(y) * 78.233 + float(s) * 37.719) * 43758.5453, 1.0)


func poi_enemies(c: Vector2i, kinds: Array, n: int, spread := 5, champ := true) -> void:
	var bi := biome_at(c.x, c.y)
	var dist := Vector2(c).distance_to(Vector2(SEEDS[0])) / WS
	var mult: float = 1.0 + int(Game.BIO[bi]["tier"]) * 0.28 + 0.08
	for k in n:
		var cc := c + Vector2i(pop_rng.randi_range(-spread, spread), pop_rng.randi_range(-spread, spread))
		if is_floor(cc) and not block.has(cc):
			spawns.append({"k": kinds[pop_rng.randi() % kinds.size()], "pos": cell_pos(cc), "mult": mult, "elite": pop_rng.randf() < 0.1, "tint": Game.BIO[bi]["tint"]})
	if champ:
		add_champion(c + Vector2i(2, 2), 1.15)


var cur_poi_type := ""


func poi_chest(c: Vector2i, rare := false) -> void:
	# meno scrigni nei luoghi: quelli comuni compaiono meta' delle volte, i preziosi non sono garantiti
	if not rare and randf() < 0.75:
		return
	if rare and randf() < 0.6:
		rare = false
	var cc := free_spot(c, Vector2i(1, 1))
	if cc.x < 0:
		return
	var ch := add_prop("chest", cc)
	if ch != null:
		ch.set_meta("poi", cur_poi_type)
		ch.rare = rare
		if rare:
			ch.spr.modulate = Color(1.6, 1.3, 0.6)
			Game.make_light(ch, Vector2(0, -8), Color(1.0, 0.85, 0.4), 1.0, 0.8)


func poi_scatter(names: Array, c: Vector2i, n: int, rx: int, ry: int) -> void:
	if names.has("crate_top") or names.has("barrel_top"):
		n = maxi(1, n / 2)   # meno casse e barili sparsi
	for i in n:
		try_place(names[randi() % names.size()], c + Vector2i(randi_range(-rx, rx), randi_range(-ry, ry)))


func poi_trees(c: Vector2i, n: int, rx: int, ry: int) -> void:
	for i in n:
		place_tree("top_dead_%d" % (randi() % 4), c + Vector2i(randi_range(-rx, rx), randi_range(-ry, ry)))


func build_poi(po: Dictionary) -> void:
	var c: Vector2i = po["cell"]
	seed(world_seed * 131 + int(po["id"]) * 977)
	var tpl: Dictionary = PoiData.by_id(str(po.get("tpl", "")))
	var rad := int(tpl.get("r", 15))
	clear_disc(c, rad)
	for dy in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			var q := c + Vector2i(dx, dy)
			if inb(q) and grid[idx(q)] == 1:
				reach[idx(q)] = 1
	var rare := randf() < 0.4
	var s_first := spawns.size()
	cur_poi_type = str(po["type"])
	if tpl.is_empty():
		legacy_build(str(po["type"]), c, rare)
	else:
		run_ops(c, tpl["ops"], randf() < 0.5, rare)
		if tpl.get("champ", true):
			add_champion(c + Vector2i(2, 2), 1.15)
	cur_poi_type = ""
	# nemici del luogo: servono alle missioni "libera"
	var mine: Array = []
	for i in range(s_first, spawns.size()):
		spawns[i]["poi"] = int(po["id"])
		mine.append(spawns[i])
	po["spawns"] = mine
	po["built"] = true
	for qid in quest_defs:
		var qd: Dictionary = quest_defs[qid]
		if qd.get("poi_id", -1) == int(po["id"]) and qd["type"] == "poi_fetch" and quest_state(qid) == "active":
			spawn_quest_item(qid, true)


func legacy_build(t: String, c: Vector2i, rare: bool) -> void:
	match t:
		"farm":
			try_place("roof_4x3_ash", c + Vector2i(-5, -5), true)
			try_place("roof_3x2_ash", c + Vector2i(3, -4), true)
			fence_line(c + Vector2i(-10, -8), c + Vector2i(10, -8), 7, 10, false)
			fence_line(c + Vector2i(-10, 7), c + Vector2i(10, 7), 3, 6, false)
			fence_line(c + Vector2i(-10, -7), c + Vector2i(-10, 6), 9, 12, false)
			try_place("well_top", c + Vector2i(1, 1))
			try_place("cart_top", c + Vector2i(-6, 3))
			poi_scatter(["hay_top"], c, 4, 9, 4)
			poi_scatter(["barrel_top", "crate_top", "sack_top"], c, 4, 8, 4)
			poi_trees(c, 4, 11, 8)
			try_place("skullpile", c + Vector2i(5, 3))
			poi_enemies(c, ["zombie", "ghoul", "skeleton"], 5)
			poi_chest(c + Vector2i(6, 2), rare)
		"church":
			try_place("chapel_top_ash", c + Vector2i(-2, -7), true)
			fence_line(c + Vector2i(-12, -9), c + Vector2i(12, -9), 11, 14, true)
			fence_line(c + Vector2i(-12, 10), c + Vector2i(12, 10), 11, 14, true)
			poi_scatter(["grave_cross_0", "grave_mound_1", "grave_slab_0", "grave_cross_1", "grave_mound_0"], c, 11, 10, 7)
			try_place("statue_top", c + Vector2i(4, 4))
			try_place("lamp_top", c + Vector2i(-4, 2), true)
			try_place("lamp_top", c + Vector2i(4, 2), true)
			poi_enemies(c, ["cultist", "skeleton", "wraith"], 5)
			poi_chest(c + Vector2i(-6, 3), true)
		"mill":
			try_place("mill_top", c + Vector2i(-3, -3), true)
			poi_scatter(["hay_top"], c, 3, 9, 8)
			try_place("cart_top", c + Vector2i(6, 4))
			try_place("well_top", c + Vector2i(-7, 4))
			poi_scatter(["barrel_top", "crate_top", "sack_top"], c, 5, 9, 8)
			poi_trees(c, 3, 11, 9)
			poi_enemies(c, ["ghoul", "bat", "zombie"], 4)
			poi_chest(c + Vector2i(5, -6), rare)
		"altar":
			for i in 8:
				var a := TAU * i / 8.0 + 0.2
				try_place("menhir_top_cem", c + Vector2i(roundi(cos(a) * 7.0), roundi(sin(a) * 7.0)))
			add_prop("altar", c)
			for i in 4:
				add_prop("candelabra", c + Vector2i(roundi(cos(i * TAU / 4.0 + 0.8) * 3.0), roundi(sin(i * TAU / 4.0 + 0.8) * 3.0)))
			poi_scatter(["skullpile", "bone_skull_0", "bone_ribs_1"], c, 4, 6, 6)
			poi_enemies(c, ["wraith", "cultist", "ghoul"], 5)
			poi_chest(c + Vector2i(0, 5), true)
		"bandits":
			try_place("tent_top_0", c + Vector2i(-6, -3))
			try_place("tent_top_1", c + Vector2i(4, -4))
			try_place("tent_top_2", c + Vector2i(-2, 4))
			try_place("campfire_top", c, true)
			try_place("cart_top", c + Vector2i(7, 3))
			poi_scatter(["crate_top", "barrel_top", "sack_top"], c, 6, 9, 6)
			poi_enemies(c, ["cultist", "skel_archer", "imp", "wolf"], 7)
			poi_chest(c + Vector2i(-5, 2), rare)
			poi_chest(c + Vector2i(5, 3), false)
		"tower":
			try_place("tower_top", c + Vector2i(-2, -4), true)
			fence_line(c + Vector2i(-8, -7), c + Vector2i(8, -7), 7, 10, false)
			fence_line(c + Vector2i(-8, 6), c + Vector2i(8, 6), 7, 10, false)
			poi_scatter(["barrel_top", "crate_top"], c, 4, 7, 5)
			try_place("lamp_top", c + Vector2i(-3, 3), true)
			poi_enemies(c, ["skel_archer", "skel_archer", "gargoyle", "skeleton"], 5)
			poi_chest(c + Vector2i(5, 3), rare)
		"family":
			graveyard(c + Vector2i(-7, -5), 14, 11, "", 1)
			poi_enemies(c, ["ghoul", "skeleton", "wraith"], 5)
			poi_chest(c + Vector2i(0, 7), true)
		"cave":
			build_ruin(c + Vector2i(-8, -6), 16, 12, "cem")
			try_place("campfire_top", c + Vector2i(0, 2), true)
			poi_scatter(["log_top_0", "log_top_2", "sack_top", "bone_ribs_0", "bone_skull_2"], c, 6, 6, 4)
			poi_enemies(c, ["wolf", "wolf", "skeleton"], 6)
			poi_chest(c + Vector2i(3, -3), rare)
		"well":
			try_place("well_top", c + Vector2i(-1, -1))
			for i in 6:
				try_place("skullpile", c + Vector2i(roundi(cos(i * TAU / 6.0) * 5.0), roundi(sin(i * TAU / 6.0) * 4.0)))
			poi_scatter(["bone_skull_1", "bone_ribs_2", "bone_bones_3"], c, 5, 6, 5)
			poi_trees(c, 3, 8, 7)
			poi_enemies(c, ["wraith", "wisp", "wraith"], 6)
			poi_chest(c + Vector2i(0, 4), true)
		"ruin":
			build_ruin(c + Vector2i(-11, -8), 22, 16, "cat")
			poi_scatter(["tomb", "statue_top", "column_top"], c, 4, 9, 6)
			poi_enemies(c, ["gargoyle", "skeleton", "skel_archer"], 6)
			poi_chest(c + Vector2i(0, 1), true)
		"hamlet":
			build_hamlet(c, 4, "village")
			poi_enemies(c, ["zombie", "ghoul", "skeleton", "rat"], 7)
			poi_chest(c + Vector2i(2, 5), rare)
		"mine":
			try_place("smithy_top", c + Vector2i(-3, -4), true)
			try_place("anvil_top", c + Vector2i(4, 2))
			try_place("cart_top", c + Vector2i(-6, 4))
			poi_scatter(["crate_top", "barrel_top", "sack_top"], c, 6, 9, 6)
			poi_enemies(c, ["imp", "ooze", "gargoyle"], 5)
			poi_chest(c + Vector2i(5, -4), true)


var dest_cells := {}      # cella -> Prop distruttibile
var terr_dmg := {}        # cella di terreno -> resistenza rimasta
var dest_warn_t := 0.0
var cut_idx := {}
var cut_idx_n := -1


func register_dest(p: Prop, name: String, cells: Array, dk: String) -> void:
	if area != "world":
		return
	var info := Destruct.classify(name)
	if info.is_empty():
		return
	p.dkey = dk
	p.dm = str(info["m"])
	p.dd = str(info["d"])
	p.hp = float(info["hp"])
	p.hp_max = p.hp
	p.dlight = bool(info.get("light", false))
	p.dcells = cells
	for cc in cells:
		dest_cells[cc] = p


func terrain_breakable(c: Vector2i) -> bool:
	if not inb(c) or grid[idx(c)] != 0 or outside[idx(c)] == 1 or water[idx(c)] == 1:
		return false
	if c.x < 8 or c.y < 8 or c.x > Game.MW - 9 or c.y > Game.MH - 9:
		return false
	return biome[idx(c)] != 3


## un colpo dell'arma contro l'oggetto o il muro piu' vicino davanti al giocatore
func world_strike(pos: Vector2, face: Vector2, reach: float, arc: float, mult: float, fam: String, rolling := false) -> void:
	if area != "world":
		if skin is W3DSkin:
			StanzaViva.colpo(skin, pos, face, reach, arc, mult, fam, rolling)      # gli arredi dei sotterranei
		return
	if skin is W3DSkin and (skin as W3DSkin).hit_world_prop(pos, face, reach, arc, mult, fam, rolling):
		return
	var a0 := face.angle()
	var pc := Vector2i(floori(pos.x / Game.TS), floori(pos.y / Game.TS))
	var rr := int(ceil(reach / Game.TS)) + 1
	var best := 1e9
	var bc := Vector2i(-1, -1)
	for dy in range(-rr, rr + 1):
		for dx in range(-rr, rr + 1):
			var c := pc + Vector2i(dx, dy)
			if not inb(c):
				continue
			if dest_cells.has(c) and not is_instance_valid(dest_cells[c]):
				dest_cells.erase(c)   # l'oggetto e' stato rimosso da altro (es. area ripulita)
			if rolling:
				if not dest_cells.has(c) or not (dest_cells[c] as Prop).dlight:
					continue
			if not dest_cells.has(c) and not terrain_breakable(c):
				continue
			var v := Vector2(c) * Game.TS + Vector2(8, 8) - pos
			var d := v.length()
			if d > reach + 7.0 or d >= best or abs(angle_difference(a0, v.angle())) > arc + 0.2:
				continue
			best = d
			bc = c
	if bc.x < 0:
		return
	var p: Prop = null
	if dest_cells.has(bc):
		p = dest_cells[bc]
	var mat := ""
	var left := 0.0
	var tot := 0.0
	var drop_kind := ""
	if p != null:
		mat = p.dm
		tot = p.hp_max
		left = p.hp
		drop_kind = p.dd
	else:
		var ti := Destruct.terrain(biome[idx(bc)])
		mat = str(ti["m"])
		tot = float(ti["hp"])
		left = float(terr_dmg.get(bc, tot))
		drop_kind = str(ti["d"])
	var e := Destruct.eff(fam, mat)
	if rolling:
		left = 0.0
	else:
		var damage := 10.0 * mult * e * (1.0 + 0.04 * player.a("for"))
		if p != null and p.dlight:
			damage = maxf(damage, 16.0)   # gli oggetti leggeri cedono al primo colpo con qualsiasi arma
		left -= damage
	var cp := Vector2(bc) * Game.TS + Vector2(8, 8)
	burst(cp, Destruct.COL[mat], 6, 38.0, 0.35)
	snd2("urto_" + mat, "hit")      # urto_legno / urto_molle / urto_pietra / urto_metallo
	shake(1.2)
	var now := Time.get_ticks_msec() / 1000.0
	if not rolling and (p == null or not p.dlight) and e < 0.3 and now > dest_warn_t:
		dest_warn_t = now + 3.5
		say("TROPPO DURO: SERVE %s" % Destruct.TOOL[mat])
	if left <= 0.0:
		destroy_at(bc, p, mat, drop_kind)
		return
	if p != null:
		p.hp = left
		p.spr.self_modulate = Color(1.6, 1.6, 1.6)
		var tw := p.spr.create_tween()
		tw.tween_property(p.spr, "self_modulate", Color.WHITE, 0.14)
	else:
		terr_dmg[bc] = left
	popup(cp + Vector2(0, -14), "%d%%" % int(ceil(100.0 * left / tot)), Color(1.0, 0.9, 0.7))


func destroy_at(c: Vector2i, p: Prop, mat: String, kind: String, loot := true) -> void:
	var cp := Vector2(c) * Game.TS + Vector2(8, 8)
	if p != null:
		for cc in p.dcells:
			block.erase(cc)
			dest_cells.erase(cc)
		persist["broken"][p.dkey] = true
		cp = p.position + Vector2(0, -8)
		p.queue_free()
	else:
		grid[idx(c)] = 1
		reach[idx(c)] = 1
		terr_dmg.erase(c)
		persist["broken"]["cut:" + key(c)] = true
		cut_idx_n = -1
	burst(cp, Destruct.COL[mat], 18, 70.0, 0.55)
	snd2("rottura_" + mat, "kill")      # rottura_legno / rottura_molle / rottura_pietra / rottura_metallo
	shake(2.5)
	if not loot:
		return
	match kind:
		"albero":
			add_mat("legna", randi_range(2, 4))
			if randf() < 0.3:
				add_mat("erba", 1)
		"arbusto":
			add_mat("erba", randi_range(1, 2))
			if randf() < 0.3:
				add_mat("fungo", 1)
		"legna":
			add_mat("legna", randi_range(1, 2))
		"erba":
			add_mat("erba", randi_range(1, 2))
		"osso":
			add_mat("osso", randi_range(1, 2))
		"ferro":
			add_mat("minerale", randi_range(2, 3))
		"cristallo":
			add_mat("minerale", randi_range(2, 4))
			player.add_souls(40)
		"roccia":
			add_mat("minerale", randi_range(3, 6))
			player.add_souls(120)
		_:
			add_mat("minerale", randi_range(1, 3))
	if randf() < 0.08:
		player.add_souls(randi_range(20, 60))


## muri e alberi del bosco gia' abbattuti: li ripristina come tagliati quando il blocco viene creato
## true sull'asse delle vie principali fra le regioni (quelle di ROADS)
func on_main_road(c: Vector2i) -> bool:
	if main_road_cells.is_empty():
		for id in road_paths:
			if id is int:
				for q: Vector2i in road_paths[id]:
					main_road_cells[q] = true
	return main_road_cells.has(c)


func apply_cuts(cx: int, cy: int) -> void:
	if cut_idx_n != persist["broken"].size():
		cut_idx.clear()
		for k in persist["broken"]:
			var ks := str(k)
			if ks.begins_with("cut:world:"):
				var xy := ks.substr(10).split(",")
				var cc := Vector2i(int(xy[0]), int(xy[1]))
				var ck := Vector2i(cc.x / CH, cc.y / CH)
				if not cut_idx.has(ck):
					cut_idx[ck] = []
				(cut_idx[ck] as Array).append(cc)
		cut_idx_n = persist["broken"].size()
	var lst: Array = cut_idx.get(Vector2i(cx, cy), [])
	for cc in lst:
		if inb(cc) and grid[idx(cc)] == 0:
			grid[idx(cc)] = 1
			reach[idx(cc)] = 1


func fp_w(nm: String) -> int:
	if nm.begins_with("roof_"):
		return int(nm.split("_")[1].split("x")[0])
	return tex_fp(nm).x


## esegue le istruzioni di un modello (luogo o micro-composizione) attorno alla cella c
func run_ops(c: Vector2i, ops: Array, flip: bool, rare: bool) -> void:
	for op in ops:
		match str(op[0]):
			"p", "pf":
				var nm: String = op[1]
				var dx := int(op[2])
				var dy := int(op[3])
				if flip:
					dx = -dx - (fp_w(nm) - 1)
				try_place(nm, c + Vector2i(dx, dy), str(op[0]) == "pf")
			"t":
				var dxt := int(op[2])
				place_tree(str(op[1]), c + Vector2i(-dxt if flip else dxt, int(op[3])))
			"a":
				var dxa := int(op[2])
				add_prop(str(op[1]), c + Vector2i(-dxa if flip else dxa, int(op[3])))
			"f":
				var x0 := int(op[1])
				var x1 := int(op[3])
				var g0 := int(op[5])
				var g1 := int(op[6])
				if flip and int(op[2]) == int(op[4]):
					var ln := x1 - x0
					var nx0 := -x1
					var nx1 := -x0
					x0 = nx0
					x1 = nx1
					var ng0 := ln - g1
					var ng1 := ln - g0
					g0 = ng0
					g1 = ng1
				fence_line(c + Vector2i(x0, int(op[2])), c + Vector2i(x1, int(op[4])), g0, g1, bool(op[7]))
			"r":
				poi_scatter(op[1], c, int(op[2]), int(op[3]), int(op[4]))
			"tr":
				poi_trees(c, int(op[1]), int(op[2]), int(op[3]))
			"ring":
				var rr := float(op[2])
				var nn := int(op[3])
				var ph := float(op[4]) if op.size() > 4 else 0.2
				for i in nn:
					var a := TAU * i / float(nn) + ph
					try_place(str(op[1]), c + Vector2i(roundi(cos(a) * rr), roundi(sin(a) * rr)))
			"grid":
				for ix in int(op[4]):
					for iy in int(op[5]):
						place_tree(str(op[1]) + str(randi() % 4), c + Vector2i(int(op[2]) + ix * int(op[6]), int(op[3]) + iy * int(op[6])))
			"c":
				var rv = op[3]
				var is_rare: bool = (rare if str(rv) == "r" else bool(rv))
				var dxc := int(op[1])
				poi_chest(c + Vector2i(-dxc if flip else dxc, int(op[2])), is_rare)
			"e":
				poi_enemies(c, op[1], int(op[2]), int(op[3]), false)
			"k":
				add_champion(c + Vector2i(2, 2), 1.15)
			"gy":
				graveyard(c + Vector2i(int(op[1]), int(op[2])), int(op[3]), int(op[4]), "", int(op[5]))
			"ru":
				build_ruin(c + Vector2i(int(op[1]), int(op[2])), int(op[3]), int(op[4]), str(op[5]))
			"ha":
				build_hamlet(c, int(op[1]), str(op[2]))
			"legacy":
				legacy_build(str(op[1]), c, rare)
			"at":
				run_ops(c + Vector2i(int(op[1]), int(op[2])), [op[3]], false, rare)


## dettagli sparsi: piccole composizioni (cumuli di sassi, tombe isolate, carri, ossa...) in ogni blocco
func micro_chunk(key: Vector2i, eager: bool) -> void:
	PoiData.ensure_loaded()
	var r0 := chunk_cells(key)
	var n := 2 + (1 if randf() < 0.5 else 0)
	for k in n:
		var c := Vector2i(randi_range(r0.position.x + 4, r0.end.x - 5), randi_range(r0.position.y + 4, r0.end.y - 5))
		if not inb(c) or reach[idx(c)] != 1 or road[idx(c)] == 1 or block.has(c) or outside[idx(c)] == 1:
			continue
		if not far_from_sites(c, 36.0 if eager else 20.0, 12.0):
			continue
		var tpl: Dictionary = PoiData.pick(PoiData.micro, biome[idx(c)], micro_rng)
		if tpl.is_empty():
			continue
		run_ops(c, tpl["ops"], randf() < 0.5, randf() < 0.4)


## oggetti piazzati a mano con l'editor (godot/data/world_edits.json): coordinate assolute, applicati chunk per chunk
var edit_buckets := {}
var edits_loaded := false


var edits_cache := {}
var edits_cached := false


## contenuto di world_edits.json (res:// poi user://), letto una volta sola
func edits_data() -> Dictionary:
	if not edits_cached:
		edits_cached = true
		var paths: Array = ["res://data/world_edits.json", "user://world_edits.json"]
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--edits="):
				paths = [a.substr(8)]
		for path in paths:
			if FileAccess.file_exists(path):
				var d = JSON.parse_string(FileAccess.open(path, FileAccess.READ).get_as_text())
				if d is Dictionary:
					edits_cache = d
	return edits_cache


## correzioni dipinte a mano: terreno (1 pavimento, 2 ostacolo, 3 acqua, 4 strada) e bioma, a tratti [y, x0, x1, valore]
func apply_paint() -> void:
	var pa: Dictionary = edits_data().get("paint", {})
	bio_ovr.resize(Game.MW * Game.MH)
	bio_ovr.fill(255)
	for run in pa.get("t", []):
		var y := int(run[0])
		for x in range(int(run[1]), int(run[2]) + 1):
			var p := Vector2i(x, y)
			if not inb(p) or x < 3 or y < 3 or x >= Game.MW - 3 or y >= Game.MH - 3:
				continue
			var i := idx(p)
			match int(run[3]):
				1:
					grid[i] = 1
					ovr[i] = 1
					water[i] = 0
				2:
					grid[i] = 0
					ovr[i] = 2
					water[i] = 0
					road[i] = 0
				3:
					grid[i] = 0
					ovr[i] = 2
					water[i] = 1
					road[i] = 0
				4:
					if water[i] == 1:
						water[i] = 0
						bridge[i] = 1
					grid[i] = 1
					ovr[i] = 1
					road[i] = 1
	for run in pa.get("b", []):
		var yb := int(run[0])
		for xb in range(int(run[1]), int(run[2]) + 1):
			if xb >= 0 and yb >= 0 and xb < Game.MW and yb < Game.MH:
				bio_ovr[yb * Game.MW + xb] = int(run[3])


## con world_edits.json che contiene "seed" il mondo e' sempre lo stesso: gli oggetti piazzati a mano restano al loro posto
func new_seed() -> int:
	if int(edits_data().get("seed", 0)) > 0:
		return int(edits_data()["seed"])
	return randi() % 100000


func edit_anchor(op: Array) -> Vector2i:
	match str(op[0]):
		"p", "pf", "t", "a", "grid":
			return Vector2i(int(op[2]), int(op[3]))
		"c", "f", "gy", "ru", "at":
			return Vector2i(int(op[1]), int(op[2]))
	return Vector2i(-1, -1)


func load_world_edits() -> void:
	edits_loaded = true
	for op in edits_data().get("ops", []):
		var a := edit_anchor(op)
		if a.x < 0 or a.y < 0:
			continue
		var key := Vector2i(a.x / CH, a.y / CH)
		if not edit_buckets.has(key):
			edit_buckets[key] = []
		(edit_buckets[key] as Array).append(op)


## popolazione (nemici, campioni, animali): il seme del mondo e' fisso, questo sale cambia a ogni nuova partita
var pop_salt := 0
var pop_rng := RandomNumberGenerator.new()
var dump_objects := false
var rem_buckets := {}
var rem_built := false


## oggetti generati dal gioco che l'editor ha tolto: [tipo, x, y]; si cancellano a fine blocco, prima del disegno
func apply_removals(key: Vector2i) -> void:
	if dump_objects:
		return
	if not rem_built:
		rem_built = true
		for r in edits_data().get("remove", []):
			var k := Vector2i(int(r[1]) / CH, int(r[2]) / CH)
			if not rem_buckets.has(k):
				rem_buckets[k] = []
			(rem_buckets[k] as Array).append(r)
	if not rem_buckets.has(key):
		return
	for r in rem_buckets[key]:
		var rc := Vector2i(int(r[1]), int(r[2]))
		for n in ents.get_children():
			if n is Prop and n.scene and n.kind == str(r[0]) and n.cell == rc:
				var f := tex_fp(n.kind)
				for dy in f.y:
					for dx in f.x:
						block.erase(Vector2i(rc.x + dx, rc.y + dy))
				n.queue_free()
				break


func apply_world_edits(key: Vector2i) -> void:
	if dump_objects:
		return
	if not edits_loaded:
		load_world_edits()
	if edit_buckets.has(key):
		var keep := road_keep      # gli oggetti messi a mano con l'editor hanno la precedenza sui sentieri
		road_keep = {}
		run_ops(Vector2i.ZERO, edit_buckets[key], false, false)
		road_keep = keep


func road_detail_chunk(key: Vector2i) -> void:
	var r0 := chunk_cells(key)
	var det := {
		0: ["cart_top", "hay_top", "grave_cross_0", "lamp_top", "stump_top"],
		1: ["grave_cross_1", "grave_mound_0", "skullpile", "grave_slab_0"],
		2: ["log_top_0", "stump_top", "skullpile", "log_top_3"],
		3: ["log_top_1", "stump_top", "bone_ribs_1"],
		4: ["column_top", "statue_top", "grave_cross_0"],
		5: ["crystal_top_ice", "menhir_top_ice", "log_top_2"],
		6: ["barrel_top", "cart_top", "lamp_top", "lamp_top"],
	}
	for y in range(maxi(6, r0.position.y), mini(Game.MH - 6, r0.end.y)):
		for x in range(maxi(6, r0.position.x), mini(Game.MW - 6, r0.end.x)):
			var i := y * Game.MW + x
			if road[i] != 1 or cobble[i] == 1 or randf() >= 0.018:
				continue
			var offs: Array[Vector2i] = [Vector2i(0, 3), Vector2i(0, -4), Vector2i(4, 0), Vector2i(-4, 0), Vector2i(3, 3), Vector2i(-3, -3)]
			var off: Vector2i = offs[randi() % 6]
			var lst: Array = det[biome[i]]
			var nm: String = lst[randi() % lst.size()]
			try_place(nm, Vector2i(x, y) + off, nm == "lamp_top")


func mm_mark_poi(cell: Vector2i) -> void:
	if mm_img == null:
		return
	for ddy in range(-2, 3):
		for ddx in range(-2, 3):
			var q := cell + Vector2i(ddx, ddy)
			if inb(q):
				mm_img.set_pixelv(q, Color(0.85, 0.5, 1.0))
	mm_tex.update(mm_img)


func poi_tick() -> void:
	if side_scroll_active or area != "world" or player == null:
		return
	var pc := Vector2i(floori(player.position.x / (CH * Game.TS)), floori(player.position.y / (CH * Game.TS)))
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var k := pc + Vector2i(dx, dy)
			if not poi_buckets.has(k):
				continue
			for po in poi_buckets[k]:
				var key_p := "poi:%d" % int(po["id"])
				if persist["opened"].has(key_p):
					continue
				if cell_pos(po["cell"]).distance_to(player.position) < 340.0:
					persist["opened"][key_p] = true
					say("LUOGO SCOPERTO: %s" % po["n"])
					snd("page")
					mm_mark_poi(po["cell"])

func biome_at(x: int, y: int) -> int:
	var wx := x + 90.0 * gn_wz.get_noise_2d(x, y)
	var wy := y + 90.0 * gn_wz.get_noise_2d(x + 500, y + 500)
	var best := 0
	var bd := 1e12
	for si in SEEDS.size():
		var d: float = ((wx - SEEDS[si].x) * (wx - SEEDS[si].x) + (wy - SEEDS[si].y) * (wy - SEEDS[si].y)) / (float(bio_w[si]) * float(bio_w[si]))
		if d < bd:
			bd = d
			best = si
	return best


## genera il terreno di un blocco: bioma, ostacoli, costa (usa le strade e i fiumi gia' tracciati)
func gen_chunk(cx: int, cy: int) -> void:
	var key := Vector2i(cx, cy)
	if gen_chunks.has(key) or cx < 0 or cy < 0 or cx * CH >= Game.MW or cy * CH >= Game.MH:
		return
	gen_chunks[key] = false
	var w := Game.MW
	for y in range(cy * CH, mini((cy + 1) * CH, Game.MH)):
		for x in range(cx * CH, mini((cx + 1) * CH, w)):
			var i := y * w + x
			var best: int
			if (x & 1) == 0 and (y & 1) == 0:
				best = biome_at(x, y)
			elif (y & 1) == 0:
				best = biome[i - 1]
			elif (x & 1) == 0:
				best = biome[i - w]
			else:
				best = biome[i - w - 1]
			if bio_ovr.size() > i and bio_ovr[i] != 255:
				best = bio_ovr[i]
			biome[i] = best
			var thr: float = Game.BIO[best]["thr"]
			var nxc := (x - 480.0) / 538.0
			var nyc := (y - 352.0) / 397.0
			var edge := x < 3 or y < 3 or x >= w - 3 or y >= Game.MH - 3 or sqrt(nxc * nxc + nyc * nyc) + 0.30 * gn_cz.get_noise_2d(x, y) > 1.0
			outside[i] = 1 if edge else 0
			var g := 1 if (not edge and gn_nz.get_noise_2d(x, y) <= thr) else 0
			var o := ovr[i]
			if o == 1:
				g = 1
			elif o == 2:
				g = 0
			grid[i] = g
			reach[i] = g


var prof_t := 0


func prof(label: String) -> void:
	if testing and OS.get_cmdline_user_args().has("--prof"):
		var n := Time.get_ticks_msec()
		print("PROF ", label, " ", n - prof_t, " ms")
		prof_t = n


func gen_world() -> void:
	prof_t = Time.get_ticks_msec()
	init_layout()
	Game.MW = WORLD_W
	Game.MH = WORLD_H
	var n := Game.MW * Game.MH
	for arr in [grid, room_of, biome, outside, road, cobble, water, bridge, reach, ovr]:
		arr.resize(n)
	grid.fill(0)
	room_of.fill(-1)
	biome.fill(0)
	outside.fill(1)
	road.fill(0)
	cobble.fill(0)
	water.fill(0)
	bridge.fill(0)
	reach.fill(0)
	ovr.fill(0)
	gen_chunks.clear()
	spawn_buckets.clear()
	spawn_indexed = 0
	gn_nz = FastNoiseLite.new()
	gn_nz.seed = world_seed
	gn_nz.frequency = 0.055
	gn_nz.fractal_octaves = 2
	gn_wz = FastNoiseLite.new()
	gn_wz.seed = world_seed + 7
	gn_wz.frequency = 0.011
	gn_wz.fractal_octaves = 3
	gn_cz = FastNoiseLite.new()
	gn_cz.seed = world_seed + 33
	gn_cz.frequency = 0.012
	gn_cz.fractal_octaves = 3
	# radure, strade e luoghi d'interesse (tracciati sul mondo intero: costano poco)
	clear_rect(SEEDS[0], Vector2i(27, 21))
	for si in range(1, SEEDS.size()):
		clear_disc(SEEDS[si], 15)
	clear_rect(SEEDS[6], Vector2i(31, 23))
	for e in ENTR.values():
		clear_disc(e, 4)
	prof("alloc+clear")
	river_courses = fiumi_corsi()
	for cr: Array in river_courses:
		carve_course(cr)
	prof("fiumi")
	for ri in ROADS.size():
		road_paths[ri] = carve_path(SEEDS[ROADS[ri][0]], SEEDS[ROADS[ri][1]])
	trails = []
	_trail(SEEDS[3], ENTR["dF"])
	_trail(SEEDS[2], ENTR["d0"])
	_trail(SEEDS[1], ENTR["d1"])
	_trail(SEEDS[4], ENTR["d2"])
	_trail(SEEDS[6], ENTR["d3"])
	_trail(SEEDS[2], ENTR["d4"])
	_trail(SEEDS[3], ENTR["d5"])
	_trail(SEEDS[5], ENTR["d6"])
	clear_cathedral_site()
	clear_rito_site()
	clear_torre_site()
	_trail(SEEDS[1], ENTR["d7"] + Vector2i(9, 5))      # il sentiero arriva alla facciata da sud
	_trail(ENTR["d7"] + Vector2i(9, 5), ENTR["d7"] + Vector2i(0, 1))
	# le grandi strutture si vedono tutte: si decidono ora, e sono le strade a girarci intorno
	world_plan = WorldPlan.make(self)
	var bent := WorldPlan.bend_roads(self)
	for graves: Vector2i in world_plan["cemeteries"]:
		clear_disc(graves, 11)
	if testing:
		print("PIANO grandi strutture=", world_plan["large"].size(), " cimiteri nuovi=", world_plan["cemeteries"].size(), " strade piegate=", bent)
	prof("strade")
	apply_paint()
	# cancelli: al centro del ponte della strada indicata
	gate_cell.clear()
	for gd in GATE_DEF:
		var bc: Array = []
		for pc in road_paths.get(int(gd["road"]), []):
			if bridge[idx(pc)] == 1:
				bc.append(pc)
		if bc.size() > 0:
			gate_cell[gd["id"]] = bc[bc.size() / 2]
	gen_pois()
	luoghi_da_scena()
	# Dopo gen_pois: posizioni, ID e RNG dei luoghi restano identici alle partite precedenti.
	RoadNetwork.generate(self)
	strade_da_scena()
	PaesePalude.scava(self)
	PiazzalePedaggio.spiana(self)
	prof("collegamenti POI")
	# zone "eager": intorno ai centri regione il terreno e' generato subito (li' ci sono le strutture pianificate)
	var zones: Array = []
	for sc in SEEDS:
		zones.append([sc, Vector2i(40, 36)])
	zones.append([ENTR["dF"], Vector2i(16, 16)])
	var core := {}
	for z in zones:
		var c0: Vector2i = z[0]
		var h: Vector2i = z[1]
		for cy in range(maxi(0, (c0.y - h.y) / CH), mini((Game.MH - 1) / CH, (c0.y + h.y) / CH) + 1):
			for cx in range(maxi(0, (c0.x - h.x) / CH), mini((Game.MW - 1) / CH, (c0.x + h.x) / CH) + 1):
				core[Vector2i(cx, cy)] = true
	eager_chunks = core.keys()
	var ring := {}
	for k in core:
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				ring[Vector2i(k.x + dx, k.y + dy)] = true
	for k in ring:
		gen_chunk(k.x, k.y)
	prof("terreno zone (%d blocchi)" % ring.size())


func river_protected(c: Vector2i) -> bool:
	if absi(c.x - SEEDS[0].x) < 29 and absi(c.y - SEEDS[0].y) < 23:
		return true
	for si in range(1, SEEDS.size()):
		if Vector2(c).distance_to(Vector2(SEEDS[si])) < 17.0:
			return true
	for e in ENTR.values():
		if Vector2(c).distance_to(Vector2(e)) < 7.0:
			return true
	return false


## FIUMI (5 dic): il corso vero dei fiumi sta in scenes/mondo/fiumi.tscn, un Path3D per fiume (punti in celle della mappa,
## la radice e' spostata per combaciare coi blocchi del mondo). L'inclinazione (tilt) di ogni punto e' la larghezza:
## il raggio dell'acqua in celle. Senza la scena il corso si calcola dai punti di controllo (RIVERS) con i meandri.
const FIUMI_FILE := "res://scenes/mondo/fiumi.tscn"
var river_courses: Array = []     # per fiume: [PackedVector2Array punti (celle), PackedFloat32Array raggi]


func fiumi_corsi() -> Array:
	var out: Array = []
	if ResourceLoader.exists(FIUMI_FILE):
		var ps := ResourceLoader.load(FIUMI_FILE) as PackedScene
		var root: Node = ps.instantiate() if ps != null else null
		if root != null:
			for ch in root.get_children():
				if not (ch is Path3D) or (ch as Path3D).curve == null or not (ch as Node3D).visible:
					continue
				var pt := ch as Path3D
				var cv := pt.curve
				cv.bake_interval = 1.0
				var bp := cv.get_baked_points()
				var bt := cv.get_baked_tilts()
				var pts := PackedVector2Array()
				var rs := PackedFloat32Array()
				for i in bp.size():
					var w: Vector3 = pt.transform * bp[i]
					pts.append(Vector2(w.x, w.z))
					rs.append(bt[i] if i < bt.size() and bt[i] > 0.3 else 3.0)
				if pts.size() >= 2:
					out.append([pts, rs])
			root.free()
			if not out.is_empty():
				return out
	for rv in RIVERS:
		out.append(river_meander(rv))
	return out


## il corso coi meandri dai punti di controllo (com'era scavato prima della scena: stessi punti, stessi raggi)
func river_meander(pts: Array) -> Array:
	var nz := FastNoiseLite.new()
	nz.seed = world_seed + 91
	nz.frequency = 0.012
	var out := PackedVector2Array()
	var rs := PackedFloat32Array()
	for i in range(pts.size() - 1):
		var a: Vector2 = Vector2(pts[i])
		var b: Vector2 = Vector2(pts[i + 1])
		var steps := int(a.distance_to(b))
		var dirv := (b - a).normalized()
		var perp := Vector2(-dirv.y, dirv.x)
		for s in steps:
			var t := float(s) / steps
			var meander := sin((i + t) * 2.4) * 16.0 + sin((i + t) * 7.0) * 7.0 + nz.get_noise_2d(a.x + dirv.x * s, a.y + dirv.y * s) * 18.0
			var p := a.lerp(b, t) + perp * meander
			out.append(p)
			rs.append(3.0 + 1.0 * sin((i * 40 + s) * 0.09) + nz.get_noise_2d(p.x * 3, p.y * 3) * 0.6)
	return [out, rs]


## scava l'acqua lungo il corso (fra due punti lontani piu' di una cella riempie il tratto)
func carve_course(cr: Array) -> void:
	var pts: PackedVector2Array = cr[0]
	var rs: PackedFloat32Array = cr[1]
	for k in pts.size():
		_river_disc(pts[k], rs[k])
		if k + 1 < pts.size():
			var n := int(pts[k].distance_to(pts[k + 1]))
			for q in range(1, n):
				var t := float(q) / n
				_river_disc(pts[k].lerp(pts[k + 1], t), lerpf(rs[k], rs[k + 1], t))


func _river_disc(p: Vector2, r: float) -> void:
	for dy in range(-4, 5):
		for dx in range(-4, 5):
			if dx * dx + dy * dy > r * r:
				continue
			var c := Vector2i(roundi(p.x) + dx, roundi(p.y) + dy)
			if not inb(c) or c.x < 3 or c.y < 3 or c.x >= Game.MW - 3 or c.y >= Game.MH - 3 or river_protected(c):
				continue
			grid[idx(c)] = 0
			ovr[idx(c)] = 2
			water[idx(c)] = 1


## LUOGHI D'INTERESSE (5 dic): scenes/mondo/luoghi.tscn, un Marker3D per luogo (posizione in celle della mappa, meta
## "tpl" = quale luogo e' (data/poi), "id"). Spostalo per spostare il luogo, nascondilo per toglierlo, duplicalo e cambia
## "tpl" (togli "id") per aggiungerne uno. Le strade si collegano ai luoghi dove sono nella scena.
const LUOGHI_FILE := "res://scenes/mondo/luoghi.tscn"


func luoghi_da_scena() -> void:
	if not ResourceLoader.exists(LUOGHI_FILE):
		return
	var ps := ResourceLoader.load(LUOGHI_FILE) as PackedScene
	if ps == null:
		return
	var root := ps.instantiate()
	var per_id := {}
	for po: Dictionary in pois:
		per_id[int(po["id"])] = po
	var nuovi: Array = []
	var visti := {}
	for mk in root.get_children():
		if not (mk is Node3D):
			continue
		var w: Vector3 = (mk as Node3D).position
		var c := Vector2i(roundi(w.x), roundi(w.z))
		var tpl := str(mk.get_meta("tpl", ""))
		var t: Dictionary = PoiData.by_id(tpl)
		if mk.has_meta("id") and per_id.has(int(mk.get_meta("id"))):
			var po: Dictionary = per_id[int(mk.get_meta("id"))]
			visti[int(po["id"])] = true
			if not (mk as Node3D).visible:
				continue
			po["cell"] = c
			if tpl != "" and tpl != str(po["tpl"]) and not t.is_empty():
				po["tpl"] = tpl
				po["type"] = str(t["type"])
				po["n"] = str(t["name"])
			nuovi.append(po)
		elif (mk as Node3D).visible and not t.is_empty():
			nuovi.append({"id": -1, "type": str(t["type"]), "tpl": tpl, "cell": c, "n": str(t["name"])})
	for id in root.get_meta("ids", []):
		visti[int(id)] = visti.get(int(id), false)
	root.free()
	# i luoghi nati dopo la scritta della scena (non li conosce): restano come li fa il codice
	for po: Dictionary in pois:
		if not visti.has(int(po["id"])):
			nuovi.append(po)
	var next_id := 0
	for po: Dictionary in pois:
		next_id = maxi(next_id, int(po["id"]) + 1)
	for po: Dictionary in nuovi:
		if int(po["id"]) < 0:
			po["id"] = next_id
			next_id += 1
	pois = nuovi
	poi_buckets.clear()
	for po: Dictionary in pois:
		var key := Vector2i((po["cell"] as Vector2i).x / CH, (po["cell"] as Vector2i).y / CH)
		if not poi_buckets.has(key):
			poi_buckets[key] = []
		(poi_buckets[key] as Array).append(po)


## NEMICI DEL MONDO (5 dic): scenes/mondo/nemici.tscn, un Marker3D per nemico (celle della mappa; meta k, mult, elite,
## tint), raggruppati per zona solo per ordine. Se la scena c'e', i nemici che il codice metteva in una zona della logica
## si sostituiscono con quelli della scena che ci stanno dentro (spostati, tolti o aggiunti in Godot)
const NEMICI_FILE := "res://scenes/mondo/nemici.scn"      # binaria: migliaia di nodi si caricano in fretta
var nemici_scena = null       # zona -> Array di voci; null = da leggere


func _nemici_del_blocco(key: Vector2i, s0: int, _eager: bool) -> void:
	for i in range(s0, spawns.size()):
		(spawns[i] as Dictionary)["fz"] = key      # nato da questa zona (serve a scrivere la scena)
	if nemici_scena == null:
		nemici_scena = {}
		var tn := Time.get_ticks_msec()
		if ResourceLoader.exists(NEMICI_FILE):
			var ps := ResourceLoader.load(NEMICI_FILE) as PackedScene
			var tl := Time.get_ticks_msec() - tn
			if ps != null:
				# letta senza istanziarla (migliaia di nodi): i gruppi stanno nell'origine
				var st := ps.get_state()
				for i in st.get_node_count():
					var meta := {}
					var w := Vector3.ZERO
					var vis := true
					for q in st.get_node_property_count(i):
						var pn := str(st.get_node_property_name(i, q))
						if pn == "position":
							w = st.get_node_property_value(i, q)
						elif pn == "transform":
							w = (st.get_node_property_value(i, q) as Transform3D).origin
						elif pn == "visible":
							vis = bool(st.get_node_property_value(i, q))
						elif pn.begins_with("metadata/"):
							meta[pn.substr(9)] = st.get_node_property_value(i, q)
					if not meta.has("k") or not vis:
						continue
					var pos := Vector2(w.x, w.z) * Game.TS
					var kz := Vector2i(floori(pos.x / (CH * Game.TS)), floori(pos.y / (CH * Game.TS)))
					if not nemici_scena.has(kz):
						nemici_scena[kz] = []
					(nemici_scena[kz] as Array).append({"k": str(meta["k"]), "pos": pos, "mult": float(meta.get("mult", 1.0)),
						"elite": bool(meta.get("elite", false)), "tint": meta.get("tint", Color.WHITE)})
				nemici_scena["_on"] = true
				print("NEMICI dalla scena di Godot: zone=", nemici_scena.size() - 1, " letti in ", Time.get_ticks_msec() - tn, " ms (file ", tl, " ms)")
	if not nemici_scena.has("_on") or spawn_indexed > s0:
		_dirada_gruppi(key, s0)
		_paese_senza_mostri(s0)
		return
	spawns.resize(s0)
	for e: Dictionary in nemici_scena.get(key, []):
		var e2 := e.duplicate()
		e2["fz"] = key
		spawns.append(e2)
	_dirada_gruppi(key, s0)
	_paese_senza_mostri(s0)


## MOMENTI DI RIPOSO: i nemici del mondo stavano troppo fitti, soprattutto vicino al villaggio. Dei gruppi nati in questo blocco
## se ne tiene solo una parte (di piu' man mano che ci si allontana) e qualche blocco vicino resta del tutto libero.
## Deterministico per mondo e blocco; i gruppi restano interi; i luoghi (POI) con un incarico non si toccano.
const RIPOSO_GRUPPO := 7.0        # celle: i nemici a questa distanza fanno gruppo
func _dirada_gruppi(key: Vector2i, s0: int) -> void:
	if run_mode or spawn_indexed > s0 or spawns.size() - s0 < 2:
		return
	var home := Vector2(SEEDS[0])
	var mid := (Vector2(key) + Vector2(0.5, 0.5)) * float(CH)
	var dist := mid.distance_to(home)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world_seed, key.x, key.y, "riposo"])
	var tieni := 0.35 if dist < 50.0 else (0.55 if dist < 110.0 else 0.75)
	var libero := dist < 110.0 and rng.randf() < 0.28      # un blocco intero senza nemici
	# i gruppi: si unisce chi sta vicino al primo del gruppo
	var gruppi: Array = []
	for i in range(s0, spawns.size()):
		var found := false
		for g: Array in gruppi:
			if (spawns[g[0]]["pos"] as Vector2).distance_to(spawns[i]["pos"]) / float(Game.TS) <= RIPOSO_GRUPPO:
				g.append(i)
				found = true
				break
		if not found:
			gruppi.append([i])
	var via := {}
	for g: Array in gruppi:
		var c := Vector2i((spawns[g[0]]["pos"] as Vector2) / float(Game.TS))
		var intoccabile := false
		for po: Dictionary in pois:
			if Vector2(po["cell"] as Vector2i).distance_to(Vector2(c)) < 14.0:
				intoccabile = true
				break
		if intoccabile:
			continue
		if libero or rng.randf() >= tieni:
			for i: int in g:
				via[i] = true
	for i in range(spawns.size() - 1, s0 - 1, -1):
		if via.has(i):
			spawns.remove_at(i)


## nel paese sulle palafitte non nascono mostri
func _paese_senza_mostri(s0: int) -> void:
	for i in range(spawns.size() - 1, maxi(s0, spawn_indexed) - 1, -1):
		if PaesePalude.al_sicuro((spawns[i]["pos"] as Vector2) / Game.TS):
			spawns.remove_at(i)


## STRADE (5 dic): scenes/mondo/strade.tscn, un Path3D per strada o sentiero (punti in celle della mappa; meta "gruppo" =
## road_paths o trails, "id" = la strada). Il mondo le genera come sempre; poi la scena comanda: una strada mossa in Godot
## lascia il vecchio tracciato (torna erba, il ponte torna fiume) e si scava sul nuovo; un Path3D nascosto o cancellato
## toglie la strada; un Path3D nuovo e' una strada nuova. Missioni, carichi e cancelli usano il tracciato nuovo.
const STRADE_FILE := "res://scenes/mondo/strade.tscn"
var strade_cambiate := 0


func strade_da_scena() -> void:
	strade_cambiate = 0
	if not ResourceLoader.exists(STRADE_FILE):
		return
	var ps := ResourceLoader.load(STRADE_FILE) as PackedScene
	if ps == null:
		return
	var root := ps.instantiate()
	var visti := {}
	var cambi: Array = []        # [gruppo, id, celle nuove (vuoto = tolta)]
	for ch in root.get_children():
		if not (ch is Path3D) or (ch as Path3D).curve == null:
			continue
		var pt := ch as Path3D
		var g := str(pt.get_meta("gruppo", "road_paths"))
		var id = pt.get_meta("id", "scena:%s" % pt.name)
		visti["%s|%s" % [g, str(id)]] = true
		if not pt.visible:
			cambi.append([g, id, []])
			continue
		var orig: PackedVector2Array = pt.get_meta("orig", PackedVector2Array())
		var pts := PackedVector2Array()
		for i in pt.curve.point_count:
			var w: Vector3 = pt.transform * pt.curve.get_point_position(i)
			pts.append(Vector2(w.x, w.z))
		var uguale := pts.size() == orig.size() and pt.curve.get_point_in(0).is_zero_approx()
		if uguale:
			for i in pts.size():
				if pts[i].distance_squared_to(orig[i]) > 0.0001 or not pt.curve.get_point_out(i).is_zero_approx() or not pt.curve.get_point_in(i).is_zero_approx():
					uguale = false
					break
		if not uguale:
			cambi.append([g, id, _celle_curva(pt)])
	for chiave in root.get_meta("ids", []):        # generate quando la scena fu scritta e poi cancellate in Godot
		if not visti.has(str(chiave)):
			var parti := str(chiave).split("|", true, 1)
			var id2 = parti[1]
			if parti[0] == "trails" or parti[1].is_valid_int():
				id2 = int(parti[1])
			cambi.append([parti[0], id2, []])
	root.free()
	if cambi.is_empty():
		return
	# i vecchi tracciati di cio' che cambia
	var vecchi: Array = []
	for cb: Array in cambi:
		if cb[0] == "road_paths" and road_paths.has(cb[1]):
			vecchi.append(road_paths[cb[1]])
		elif cb[0] == "trails" and int(cb[1]) >= 0 and int(cb[1]) < trails.size():
			vecchi.append(trails[int(cb[1])])
		var nuove: Array = cb[2]
		if cb[0] == "road_paths":
			if nuove.is_empty():
				road_paths.erase(cb[1])
			else:
				road_paths[cb[1]] = nuove
		elif int(cb[1]) >= 0 and int(cb[1]) < trails.size():
			trails[int(cb[1])] = nuove
		elif not nuove.is_empty():
			trails.append(nuove)
	# celle vicine alle strade che restano: li' non si cancella niente
	var tenere := {}
	for path: Array in road_paths.values() + trails:
		for c: Vector2i in path:
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					tenere[c + Vector2i(dx, dy)] = true
	for path: Array in vecchi:
		for c: Vector2i in path:
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var q: Vector2i = c + Vector2i(dx, dy)
					if not inb(q) or tenere.has(q):
						continue
					road[idx(q)] = 0
					road_keep.erase(q)
					if bridge[idx(q)] == 1:
						bridge[idx(q)] = 0
						water[idx(q)] = 1
						grid[idx(q)] = 0
						ovr[idx(q)] = 2
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed + 717
	for cb: Array in cambi:
		var nuove: Array = cb[2]
		for c: Vector2i in nuove:
			if cb[0] == "road_paths" and not (cb[1] is int):
				road_keep[c] = true
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var q := c + Vector2i(dx, dy)
					if not inb(q) or q.x <= 2 or q.y <= 2 or q.x >= Game.MW - 3 or q.y >= Game.MH - 3:
						continue
					if water[idx(q)] == 1:
						water[idx(q)] = 0
						bridge[idx(q)] = 1
					grid[idx(q)] = 1
					ovr[idx(q)] = 1
					if (dx == 0 and dy == 0) or rng.randf() < 0.4:
						road[idx(q)] = 1
	main_road_cells = {}
	gate_cell.clear()
	for gd in GATE_DEF:
		var bc: Array = []
		for pc in road_paths.get(int(gd["road"]), []):
			if bridge[idx(pc)] == 1:
				bc.append(pc)
		if bc.size() > 0:
			gate_cell[gd["id"]] = bc[bc.size() / 2]
	strade_cambiate = cambi.size()
	print("STRADE dalla scena di Godot: cambiate=", cambi.size())


## le celle (collegate di lato, in ordine) lungo la curva di un Path3D
func _celle_curva(pt: Path3D) -> Array:
	var cv := pt.curve
	cv.bake_interval = 0.5
	var out: Array = []
	for bp: Vector3 in cv.get_baked_points():
		var w: Vector3 = pt.transform * bp
		var c := Vector2i(roundi(w.x), roundi(w.z))
		if not out.is_empty():
			var last: Vector2i = out[out.size() - 1]
			if c == last:
				continue
			if absi(c.x - last.x) + absi(c.y - last.y) > 1:
				var mid := Vector2i(c.x, last.y)
				if inb(mid):
					out.append(mid)
		if inb(c):
			out.append(c)
	return out


func clear_rect(c: Vector2i, half: Vector2i) -> void:
	for y in range(c.y - half.y, c.y + half.y + 1):
		for x in range(c.x - half.x, c.x + half.x + 1):
			var p := Vector2i(x, y)
			if inb(p) and x > 2 and y > 2 and x < Game.MW - 3 and y < Game.MH - 3 and water[idx(p)] == 0:
				grid[idx(p)] = 1
				ovr[idx(p)] = 1


func clear_disc(c: Vector2i, r: int) -> void:
	for y in range(c.y - r, c.y + r + 1):
		for x in range(c.x - r, c.x + r + 1):
			var p := Vector2i(x, y)
			if inb(p) and x > 2 and y > 2 and x < Game.MW - 3 and y < Game.MH - 3 and (x - c.x) * (x - c.x) + (y - c.y) * (y - c.y) <= r * r and water[idx(p)] == 0:
				grid[idx(p)] = 1
				ovr[idx(p)] = 1


## sentiero verso un ingresso: come carve_path, e ne ricorda l'asse
func _trail(a: Vector2i, b: Vector2i) -> void:
	var path: Array = [a]
	path.append_array(carve_path(a, b))
	trails.append(path)


func carve_path(a: Vector2i, b: Vector2i) -> Array:
	var out: Array = []
	var x := a.x
	var y := a.y
	while x != b.x or y != b.y:
		if randf() < 0.5 and x != b.x:
			x += 1 if x < b.x else -1
		elif y != b.y:
			y += 1 if y < b.y else -1
		else:
			x += 1 if x < b.x else -1
		out.append(Vector2i(x, y))
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var p := Vector2i(x + dx, y + dy)
				if inb(p) and p.x > 2 and p.y > 2 and p.x < Game.MW - 3 and p.y < Game.MH - 3:
					if water[idx(p)] == 1:
						water[idx(p)] = 0
						bridge[idx(p)] = 1
					grid[idx(p)] = 1
					ovr[idx(p)] = 1
					if (dx == 0 and dy == 0) or randf() < 0.4:
						road[idx(p)] = 1
	return out


func build_tiles_world() -> void:
	pass  # il terreno del mondo lo disegna il motore 3D


func populate_world() -> void:
	var v0 := SEEDS[0]
	Story.init_world(self)
	# villaggio: falo', anziano, ingresso della cripta finale (il falo' e' spento finche' il villaggio e' invaso)
	if Story.village_free(self):
		persist["fires"][key(v0 + Vector2i(3, 0))] = true
	add_prop("bonfire", v0 + Vector2i(3, 0))
	if not run_mode and last_fire.is_empty():
		last_fire = {"area": "world", "cell": v0 + Vector2i(3, 0)}
	var el := add_prop("elder", v0 + Vector2i(-3, -1))
	if el != null:
		el.spr.modulate = Color(0.75, 0.75, 0.85)
	place_gates()
	add_gate("d0", ENTR["d0"], Color(0.7, 0.7, 0.95))
	add_gate("dF", ENTR["dF"], Color(0.7, 0.2, 0.9))
	add_gate("d1", ENTR["d1"], Color(0.4, 0.5, 1.0))
	add_gate("d2", ENTR["d2"], Color(1.0, 0.5, 0.8))
	add_gate("d3", ENTR["d3"], Color(1.0, 0.45, 0.15))
	add_gate("d4", ENTR["d4"], Color(0.3, 0.9, 0.4))
	add_gate("d5", ENTR["d5"], Color(0.3, 0.9, 0.8))
	add_gate("d6", ENTR["d6"], Color(0.6, 0.9, 1.0))
	add_gate("d7", ENTR["d7"], Color(1.0, 0.75, 0.4))
	place_cathedral()
	place_rito()
	place_torre()
	# falo' agli altri centri regione e lungo le strade
	var fires: Array[Vector2i] = []
	for si in range(1, SEEDS.size()):
		fires.append(SEEDS[si] + Vector2i(3, 0))
	for ri in ROADS.size():
		var pth: Array = road_paths[ri]      # il percorso vero, con i giri attorno alle grandi strutture
		for k in range(45, pth.size(), 55):
			fires.append(pth[k])
	for fc in fires:
		var ok := not (world_has_rito and reserved.has(fc))      # mai sulla collina del rito o sulla sua scalinata
		for g in props:
			if g.kind == "bonfire" and Vector2(g.cell).distance_to(Vector2(fc)) < 18.0:
				ok = false
		if ok:
			add_prop("bonfire", fc)
	prof("camp/cancelli")
	# arredo: strutture, poi oggetti sparsi per regione
	place_structures()
	prof("strutture")
	place_passages()
	build_cloister(SEEDS[4] + Vector2i(16, 10))
	place_landmarks()
	place_shrines()
	place_arenas()
	quest_defs.clear()
	Story.world_setup(self)
	Taglie.world_setup(self)
	place_villagers()
	for qid2 in quest_defs:
		if quest_state(qid2) == "active" and (quest_defs[qid2]["type"] == "fetch" or quest_defs[qid2]["type"] == "poi_fetch"):
			spawn_quest_item(qid2)
	place_fauna()
	prof("luoghi/abitanti/fauna")
	place_npcs_and_pages()
	Echoes.restore(self)        # gli echi del Cronotone tornano dove sono comparsi
	world_ready = true
	if not run_mode:
		StoryBeats._reachable(self)      # dove si puo' mandare l'eroe coi cancelli chiusi: durante il caricamento, non mentre si gioca
	deferred_chunks.clear()
	if defer_far_chunks():
		for k in eager_chunks:
			deferred_chunks[k] = true      # chi porta il giocatore nel mondo completa l'area d'arrivo con ensure_area
	else:
		for k in eager_chunks:
			finalize_chunk(k, true)
	prof("finalizza %d blocchi (scatter %d ms, nook/camp %d ms)" % [eager_chunks.size() - deferred_chunks.size(), fin_prof[0] / 1000, fin_prof[1] / 1000])
	if run_mode:
		spawns.clear()
	index_spawns()
	spawn_all()


## completa un blocco: oggetti sparsi, luoghi nascosti, accampamenti nemici, fauna, terreno abbattuto dal giocatore
func finalize_chunk(key: Vector2i, eager := false) -> void:
	if gen_chunks.get(key, false):
		return
	# un blocco rimandato mantiene le regole di quelli completati al caricamento
	var was_deferred := deferred_chunks.erase(key)
	eager = eager or was_deferred
	var s0 := spawns.size()
	seed(world_seed * 7919 + key.x * 131 + key.y * 9973)
	pop_rng.seed = hash([world_seed, key.x, key.y, pop_salt])
	var tA := Time.get_ticks_usec()
	if poi_buckets.has(key):
		for po in poi_buckets[key]:
			build_poi(po)
	road_detail_chunk(key)
	res_chunk(key)
	micro_rng.seed = world_seed * 53 + key.x * 977 + key.y * 31
	micro_chunk(key, eager)
	apply_world_edits(key)
	placing_scatter = true
	scatter_chunk(key)
	placing_scatter = false
	var tB := Time.get_ticks_usec()
	nook_chunk(key)
	secret_chunk(key)
	seed(hash([world_seed, key.x, key.y, pop_salt, 1]))
	camp_chunk(key)
	apply_removals(key)
	if not eager:
		fauna_chunk(key)
	var tC := Time.get_ticks_usec()
	apply_cuts(key.x, key.y)
	fin_prof[0] += tB - tA
	fin_prof[1] += tC - tB
	_nemici_del_blocco(key, s0, eager)
	gen_chunks[key] = true
	index_spawns()
	randomize()


func chunk_cells(key: Vector2i) -> Rect2i:
	return Rect2i(key.x * CH, key.y * CH, CH, CH)


var scatter_cum: Array = []


func scatter_chunk(key: Vector2i) -> void:
	var noises := {}
	var glows := 0
	if scatter_cum.is_empty():
		for bb in Scenery.OBJECTS.size():
			var acc := 0.0
			for rr in Scenery.OBJECTS[bb]:
				acc += float(rr["d"]) * 1.8
			scatter_cum.append(acc)
	var r0 := chunk_cells(key)
	for y in range(maxi(5, r0.position.y), mini(Game.MH - 5, r0.end.y)):
		for x in range(maxi(5, r0.position.x), mini(Game.MW - 5, r0.end.x)):
			var i := y * Game.MW + x
			if reach[i] != 1 or road[i] == 1 or cobble[i] == 1:
				continue
			if absi(x - SEEDS[0].x) < 28 and absi(y - SEEDS[0].y) < 22:
				continue
			var b: int = biome[i]
			var rules: Array = Scenery.OBJECTS[b]
			var roll0 := randf()
			if roll0 >= float(scatter_cum[b]):
				continue
			for ri in rules.size():
				var r: Dictionary = rules[ri]
				var dens: float = r["d"]
				var roll := randf()
				if roll >= dens * 1.8:
					continue
				if r.has("cf"):
					var nk := b * 16 + ri
					if not noises.has(nk):
						var nz := FastNoiseLite.new()
						nz.seed = world_seed + nk * 17
						nz.frequency = r["cf"]
						noises[nk] = nz
					var n := (((noises[nk] as FastNoiseLite).get_noise_2d(x, y)) + 1.0) * 0.5
					dens *= smoothstep(r["ct"], r["ct"] + 0.15, n) * 1.8
				if roll >= dens:
					continue
				var names: Array = r["n"]
				var nm: String = names[randi() % names.size()]
				var want_fx := false
				if not Scenery.glow(nm).is_empty():
					if glows >= 2:
						continue
					want_fx = true
					glows += 1
				var pr: Prop = null
				if nm.begins_with("bush_") or nm.begins_with("circle_top"):
					place_tree(nm, Vector2i(x, y))
				else:
					pr = try_place(nm, Vector2i(x, y), want_fx)
				if pr != null:
					break


func far_from_sites(c: Vector2i, d_seed: float, d_entr: float) -> bool:
	for sc in SEEDS:
		if Vector2(c).distance_to(Vector2(sc)) < d_seed:
			return false
	for e in ENTR.values():
		if Vector2(c).distance_to(Vector2(e)) < d_entr:
			return false
	return true


func nook_chunk(key: Vector2i) -> void:
	if randf() >= 0.3:
		return
	var r0 := chunk_cells(key)
	for att in 10:
		var c := Vector2i(randi_range(r0.position.x + 5, r0.end.x - 6), randi_range(r0.position.y + 5, r0.end.y - 6))
		if not inb(c) or c.x < 12 or c.y < 12 or c.x > Game.MW - 12 or c.y > Game.MH - 12:
			continue
		if reach[idx(c)] != 1 or road[idx(c)] == 1 or not far_from_sites(c, 24.0, 14.0):
			continue
		clear_disc(c, 4)
		for dy in range(-4, 5):
			for dx in range(-4, 5):
				var p := c + Vector2i(dx, dy)
				if inb(p) and grid[idx(p)] == 1 and reach[idx(p)] == 0:
					reach[idx(p)] = 1
		nook_count += 1
		decorate_nook(c, biome[idx(c)])
		var rare := nook_count % 4 == 0
		if not rare and pop_rng.randf() < 0.7:
			continue   # non ogni angolo nascosto ha un tesoro
		var ch := add_prop("chest", c)
		if ch != null:
			ch.rare = rare
			if rare:
				ch.spr.modulate = Color(1.6, 1.3, 0.6)
				Game.make_light(ch, Vector2(0, -8), Color(1.0, 0.85, 0.4), 1.0, 0.8)
		add_group(c + Vector2i(3, 1), 2 + randi() % 2)
		if randf() < 0.6:
			add_champion(c + Vector2i(-3, 1))
		return


func camp_chunk(key: Vector2i) -> void:
	var r0 := chunk_cells(key)
	for att in 4:
		var c := Vector2i(randi_range(r0.position.x + 3, r0.end.x - 4), randi_range(r0.position.y + 3, r0.end.y - 4))
		if not inb(c) or c.x < 8 or c.y < 8 or c.x > Game.MW - 8 or c.y > Game.MH - 8:
			continue
		if reach[idx(c)] != 1 or road[idx(c)] == 1 or block.has(c):
			continue
		if Vector2(c).distance_to(Vector2(SEEDS[0])) < 30.0:
			continue
		var near_camp := false
		for g in props:
			if g.kind == "bonfire" and Vector2(g.cell).distance_to(Vector2(c)) < 9.0:
				near_camp = true
				break
		if near_camp:
			continue
		add_group(c, 1 + randi() % 4)


func fauna_chunk(key: Vector2i) -> void:
	var r0 := chunk_cells(key)
	var cfg := {
		0: [["rat", 0.5], ["bird", 0.5], ["rabbit", 0.4]],
		1: [["bird", 0.9], ["rat", 0.4]],
		2: [["deer", 1.6], ["rabbit", 1.2], ["bird", 0.8], ["fox", 0.4]],
		3: [["frog", 1.8], ["bird", 0.4]],
		4: [["bird", 0.8], ["rat", 0.4]],
		5: [["fox", 0.8], ["rabbit", 0.5]],
		6: [["rat", 0.8], ["bird", 0.5]],
	}
	var tints := {"fox": Color(1, 0.7, 0.4)}
	for att in 2:
		var c0 := Vector2i(randi_range(r0.position.x + 2, r0.end.x - 3), randi_range(r0.position.y + 2, r0.end.y - 3))
		if not inb(c0) or reach[idx(c0)] != 1:
			continue
		var bi: int = biome[idx(c0)]
		for entry in cfg[bi]:
			var cnt := int(entry[1] * 0.5) + (1 if randf() < fmod(entry[1] * 0.5, 1.0) else 0)
			for k in cnt:
				var c := c0 + Vector2i(randi_range(-6, 6), randi_range(-6, 6))
				if not inb(c) or not is_floor(c) or block.has(c) or outside[idx(c)] == 1 or water[idx(c)] == 1:
					continue
				var tn := Color.WHITE
				if bi == 5:
					tn = Color(1.6, 1.7, 1.9)
				elif tints.has(entry[0]):
					tn = tints[entry[0]]
				var cr := Critter.new()
				cr.setup(self, str(entry[0]), cell_pos(c), tn)
				ents.add_child(cr)
				critters.append(cr)


## caricamento in corsa: il terreno intorno al giocatore viene generato a blocchi, con un piccolo budget per fotogramma
func stream_update() -> void:
	if area != "world" or player == null or not world_ready:
		return
	var t0 := Time.get_ticks_usec()
	var pc := Vector2i(floori(player.position.x / (CH * Game.TS)), floori(player.position.y / (CH * Game.TS)))
	var cand: Array = []
	for dy in range(-4, 5):
		for dx in range(-4, 5):
			var k := pc + Vector2i(dx, dy)
			if k.x < 0 or k.y < 0 or k.x * CH >= Game.MW or k.y * CH >= Game.MH:
				continue
			if gen_chunks.get(k, false):
				continue
			cand.append(k)
	cand.sort_custom(func(a, b): return (a - pc).length_squared() < (b - pc).length_squared())
	for k: Vector2i in cand:
		if Time.get_ticks_usec() - t0 > 9000:
			break
		if not gen_chunks.has(k):
			gen_chunk(k.x, k.y)
			continue
		# completo il blocco solo quando i vicini hanno il terreno
		if (k - pc).length_squared() > 9:
			continue
		var ready := true
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var nk: Vector2i = k + Vector2i(dx, dy)
				if nk.x >= 0 and nk.y >= 0 and nk.x * CH < Game.MW and nk.y * CH < Game.MH and not gen_chunks.has(nk):
					ready = false
		if ready:
			finalize_chunk(k)


## genera subito (in modo sincrono) l'area attorno a un punto: per viaggi rapidi, riprese, passaggi
func ensure_area(pos: Vector2, rad := 2) -> void:
	if area != "world" or not world_ready:
		return
	var pc := Vector2i(floori(pos.x / (CH * Game.TS)), floori(pos.y / (CH * Game.TS)))
	for dy in range(-rad - 1, rad + 2):
		for dx in range(-rad - 1, rad + 2):
			gen_chunk(pc.x + dx, pc.y + dy)
	for dy in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			var k := pc + Vector2i(dx, dy)
			if k.x >= 0 and k.y >= 0 and k.x * CH < Game.MW and k.y * CH < Game.MH:
				finalize_chunk(k)


# ---------------------------------------------------------------- nemici fissi: compaiono solo vicino al giocatore
func index_spawns() -> void:
	for i in range(spawn_indexed, spawns.size()):
		var e: Dictionary = spawns[i]
		var pos: Vector2 = e["pos"]
		var k := Vector2i(floori(pos.x / (CH * Game.TS)), floori(pos.y / (CH * Game.TS)))
		if not spawn_buckets.has(k):
			spawn_buckets[k] = []
		(spawn_buckets[k] as Array).append(e)
		e["alive"] = true
		e["node"] = null
	spawn_indexed = spawns.size()


func spawn_tick() -> void:
	if side_scroll_active or area != "world" or player == null or NightDebt.active:      # di notte solo le ondate
		return
	var pc := Vector2i(floori(player.position.x / (CH * Game.TS)), floori(player.position.y / (CH * Game.TS)))
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var k := pc + Vector2i(dx, dy)
			if not spawn_buckets.has(k):
				continue
			for e in spawn_buckets[k]:
				var node = e.get("node")
				var d2: float = (e["pos"] as Vector2).distance_squared_to(player.position)
				if node != null and is_instance_valid(node):
					if d2 > 1000000.0 and not node.is_boss and not node.champ:
						enemies.erase(node)
						node.queue_free()
						e["node"] = null
				elif e["alive"] and d2 < 490000.0 and spawn_present(e) and not Story.spawn_locked(self, e):
					var en := spawn_enemy(e["k"], e["pos"], e["mult"], e["elite"], e["tint"])
					en.sref = e
					if e.has("nome"):
						en.nm = str(e["nome"])
					e["node"] = en


## quanti nemici popolano il mondo cresce con la storia: all'inizio circa la meta', poi tutti.
## La scelta e' fissa per ogni posto (non cambia avvicinandosi e allontanandosi).
func spawn_present(e: Dictionary) -> bool:
	if e.has("story") and Story.is_dead(self, e):
		return false    # i mostri dell'evento gia' uccisi non tornano al riposo
	if e.has("taglia") and Taglie.fatte(self).has(str(e["taglia"])):
		return false
	if run_mode or e.get("force", false):
		return true
	var keep := clampf(0.5 + 0.06 * float(journey_step()), 0.5, 1.0)
	var p: Vector2 = e["pos"]
	var h := absi(int(p.x) * 73856093 ^ int(p.y) * 19349663) % 1000
	return h < int(keep * 1000.0)


## ferocia dei nemici: piu' lenti e meno aggressivi all'inizio della storia, a pieno regime verso la decima tappa
func ferocity(boss: bool) -> float:
	if run_mode or player == null:
		return 1.0
	var tappa := float(journey_step())
	return clampf(0.85 + 0.015 * tappa, 0.85, 1.0) if boss else clampf(0.78 + 0.025 * tappa, 0.78, 1.0)


func spawn_all() -> void:
	for e in enemies:
		e.queue_free()
	enemies.clear()
	for k in spawn_buckets:
		for e in spawn_buckets[k]:
			e["alive"] = true
			e["node"] = null
	for c in fx.get_children():
		if c is Projectile:
			c.queue_free()
	if area == "world":
		index_spawns()
		spawn_tick()
		return
	for s in spawns:
		spawn_enemy(s["k"], s["pos"], s["mult"], s["elite"], s["tint"])
	if boss_kind != "" and not persist["bosses"].has(boss_kind):
		spawn_enemy(boss_kind, boss_pos, 1.0, false, boss_tint)


## l'area del luogo del rito, nella foresta a ovest del suo centro
func rito_rect() -> Rect2i:
	return Rect2i((SEEDS[2] as Vector2i) + RITO_OFF, RITO_FP)


## dove si arriva: davanti all'altare del libro, in cima alla scalinata
func rito_cell() -> Vector2i:
	return rito_rect().position + RITO_CIMA + Vector2i(0, 2)


## spiana il sito (come la cattedrale): niente alberi ne' macchie dove sorge la collina
func clear_rito_site() -> void:
	var site := rito_rect().grow(1)
	for y in range(site.position.y, site.end.y):
		for x in range(site.position.x, site.end.x):
			var c := Vector2i(x, y)
			if inb(c) and x > 2 and y > 2 and x < Game.MW - 3 and y < Game.MH - 3 and water[idx(c)] == 0:
				grid[idx(c)] = 1
				ovr[idx(c)] = 1


## la collina del rito: nel 3D e' la scena scenes/rituale/scenario.tscn (W3DLandmarks._rito); per la logica la collina non
## si attraversa, la piana attorno si'
func place_rito() -> void:
	var c := rito_rect().position
	world_has_rito = try_place("ritual_top", c) != null
	if world_has_rito:
		for y in RITO_FP.y:
			for x in RITO_FP.x:
				block.erase(c + Vector2i(x, y))
		# la scalinata scende oltre l'ingombro della collina: niente oggetti ne' falo' sul corridoio e sulla piazzola
		for y in range(-10, 26):
			for x in range(-10, 10):
				reserved[c + RITO_CIMA + Vector2i(x, y)] = true
		# la collina si attraversa solo per la scalinata: i muri sono quelli del 3D (W3DLandmarks.RITO_MURI)
		for y in range(-9, 22):
			for x in range(-9, 9):
				var centro := Vector2(x + 0.5, y + 0.5)
				for muro: Rect2 in W3DLandmarks.RITO_MURI:
					if muro.has_point(centro):
						block[c + RITO_CIMA + Vector2i(x, y)] = true
						break
	else:
		print("RITO: spazio occupato a ", c)


## area occupata dalla cattedrale: l'ingresso (d7) e' davanti alla sua porta
func cathedral_rect() -> Rect2i:
	var f := tex_fp("cathedral_top")
	return Rect2i(ENTR["d7"] + Vector2i(-f.x / 2, -f.y), f)


## spiana il sito della cattedrale a ovest del cimitero. Non si cerca un'area gia' libera: l'unica abbastanza grande
## nei paraggi e' la radura del cimitero, che finirebbe coperta.
func clear_cathedral_site() -> void:
	var site := cathedral_rect().grow(1)
	for y in range(site.position.y, site.end.y):
		for x in range(site.position.x, site.end.x):
			var c := Vector2i(x, y)
			if inb(c) and x > 2 and y > 2 and x < Game.MW - 3 and y < Game.MH - 3 and water[idx(c)] == 0:
				grid[idx(c)] = 1
				ovr[idx(c)] = 1


## la cattedrale in rovina sopra l'ingresso del Campanile: il portale e' davanti alla porta del campanile
func place_cathedral() -> void:
	var g: Vector2i = ENTR["d7"]
	var f := tex_fp("cathedral_top")
	var c := g + Vector2i(-f.x / 2, -f.y)
	for y in f.y:
		for x in f.x:
			var cc := c + Vector2i(x, y)
			if is_floor(cc):
				reserved.erase(cc)
				block.erase(cc)
	world_has_cathedral = try_place("cathedral_top", c) != null
	if world_has_cathedral:
		for y in f.y:
			for x in f.x:
				block.erase(c + Vector2i(x, y))
		for wall_cell in W3DLandmarks.cathedral_cells(c, f, W3DLandmarks.transept_rows(self, c, f)):
			block[wall_cell] = true
	if not world_has_cathedral:
		print("CATTEDRALE: spazio occupato a ", c)


func carve_path_peek(a: Vector2i, b: Vector2i) -> Array:
	var out: Array = []
	var x := a.x
	var y := a.y
	while x != b.x or y != b.y:
		if x != b.x and (absi(b.x - x) > absi(b.y - y) or y == b.y):
			x += 1 if x < b.x else -1
		else:
			y += 1 if y < b.y else -1
		out.append(Vector2i(x, y))
	return out


func add_group(c: Vector2i, n: int) -> void:
	var bi: int = biome[idx(c)]
	var b: Dictionary = Game.BIO[bi]
	var pool: Array = b["pool"]
	var dist := Vector2(c).distance_to(Vector2(SEEDS[0])) / WS
	var mult: float = 1.0 + int(b["tier"]) * 0.38
	var kind0: String = pool[pop_rng.randi() % pool.size()]
	if kind0 == "rat":
		n = pop_rng.randi_range(4, 6)
	if kind0 != "rat" and pop_rng.randf() < 0.6:
		n += 1
	for k in n:
		var cc := c + Vector2i(pop_rng.randi_range(-2, 2), pop_rng.randi_range(-2, 2))
		if is_floor(cc) and not block.has(cc):
			var kk: String = kind0 if (kind0 == "rat" or pop_rng.randf() < 0.5) else pool[pop_rng.randi() % pool.size()]
			spawns.append({"k": kk, "pos": cell_pos(cc), "mult": mult, "elite": pop_rng.randf() < 0.12, "tint": b["tint"]})
	if b["tier"] > 0 and pop_rng.randf() < 0.16:
		add_champion(c + Vector2i(1, 1))


func free_spot(c: Vector2i, f: Vector2i) -> Vector2i:
	for r in range(0, 8):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var cc := c + Vector2i(dx, dy)
				if area_free(cc, f):
					return cc
	return Vector2i(-1, -1)


func place_passages() -> void:
	passages.clear()
	for pd in PASSAGES:
		var ends: Array = []
		for key_e in ["a", "b"]:
			var c0: Vector2i = pd[key_e]
			clear_disc(c0, 4)
			for dy in range(-4, 5):
				for dx in range(-4, 5):
					var cc := c0 + Vector2i(dx, dy)
					if inb(cc) and grid[idx(cc)] == 1 and reach[idx(cc)] == 0:
						reach[idx(cc)] = 1
			var sp := free_spot(c0, Vector2i(2, 2))
			if sp.x < 0:
				break
			# nel mondo aperto try_place rende un segnaposto comune: qui servono due oggetti veri e distinti
			var pr := add_prop("stairs_top", sp)
			if pr == null:
				break
			pr.dest = pd["id"] + key_e
			ends.append(pr)
		if ends.size() == 2:
			passages[ends[0].dest] = ends[1].cell
			passages[ends[1].dest] = ends[0].cell
			for pr in ends:
				Game.make_light(pr, Vector2(16, 16), Color(0.55, 0.5, 0.95), 1.4, 0.55)


func use_stairs(p: Prop) -> void:
	if state != "play" or not passages.has(p.dest):
		return
	var dest_c: Vector2i = passages[p.dest]
	state = "fade"
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.3)
	tw.tween_callback(func():
		ensure_area(cell_pos(dest_c), 2)
		player.position = cell_pos(dest_c + Vector2i(2, 3))
		player.cam.reset_smoothing()
		snd("slam")
		for pd in PASSAGES:
			if p.dest.begins_with(pd["id"]):
				say(str(pd["msg"])))
	tw.tween_property(fade, "color:a", 0.0, 0.4)
	tw.tween_callback(func(): if state == "fade": state = "play")


## Chiostro dei Silenzi: cortile quadrato con portico di colonne, statua centrale, falo' nascosto e un tesoro custodito
func build_cloister(c: Vector2i) -> void:
	var hw := 11
	var hh := 7
	for dy in range(-hh - 2, hh + 3):
		for dx in range(-hw - 2, hw + 3):
			var cc := c + Vector2i(dx, dy)
			if inb(cc) and cc.x > 3 and cc.y > 3 and cc.x < Game.MW - 4 and cc.y < Game.MH - 4 and water[idx(cc)] == 0:
				grid[idx(cc)] = 1
				reach[idx(cc)] = 1
				cobble[idx(cc)] = 1 if (absi(dx) <= hw and absi(dy) <= hh) else cobble[idx(cc)]
	for dx in range(-hw, hw + 1, 2):
		if absi(dx) > 1:
			try_place("column_top", c + Vector2i(dx, -hh))
			try_place("column_top", c + Vector2i(dx, hh))
	for dy in range(-hh + 2, hh - 1, 2):
		if absi(dy) > 1:
			try_place("column_top", c + Vector2i(-hw, dy))
			try_place("column_top", c + Vector2i(hw, dy))
	try_place("statue_top", c + Vector2i(-1, -1), true)
	for p in [Vector2i(-6, -3), Vector2i(-6, 3), Vector2i(6, -3), Vector2i(6, 3), Vector2i(-8, 0), Vector2i(8, 0)]:
		try_place("tomb", c + p)
	add_prop("bonfire", c + Vector2i(0, 4))
	var ch := add_prop("chest", c + Vector2i(0, -5))
	if ch != null:
		ch.rare = true
		ch.spr.modulate = Color(1.6, 1.3, 0.6)
		Game.make_light(ch, Vector2(0, -8), Color(1.0, 0.85, 0.4), 1.0, 0.8)
	add_champion(c + Vector2i(-4, 1), 1.4)
	add_champion(c + Vector2i(4, 1), 1.4)
	add_group(c + Vector2i(0, -2), 3)


func objective() -> String:
	if NightDebt.active:
		return "NOTTE %d, %d'', BOTTINO %d" % [NightDebt.notte, maxi(0, int(NightDebt.DURATA_NOTTE - NightDebt.t)), NightDebt.bottino]
	if side_road != null:
		return side_road.objective()
	if side_scroll_active:
		if side_scroll_mode == "temporal_clearing":
			if side_scroll_ufo_escape_t > 0.0:
				return "UFO IN FUGA! SOPRAVVIVI"
			if side_scroll_weapon_t > 0.0:
				return "COLPISCI L'UFO: DANNI %d%%  |  ARMA %s" % [int(ufo_damage_frac() * 100.0), str(Rpg.FAM[side_scroll_weapon_family]["n"]).to_upper()]
			return "SCHIVA LE CADUTE, CERCA ARMI: DANNI UFO %d%%" % int(ufo_damage_frac() * 100.0)
	if run_mode:
		if run_boss_alive:
			return "SCONFIGGI IL CUSTODE!"
		if run_stage >= RUN_BOSSES.size():
			return "LA VALLE E' LIBERA"
		var left := maxi(0, int(run_boss_time() - run_t))
		return "CUSTODE IN ARRIVO %d:%02d" % [left / 60, left % 60]
	if area == CastelMalora.AREA:
		return CastelMalora.obiettivo(self)
	if area == Voce.AREA:
		return Voce.obiettivo()
	if area == Tempo.AREA:
		return Tempo.obiettivo(self)
	if not persist["bosses"].has("boss_jailer"):
		return "SCONFIGGI IL CARCERIERE" if is_demo() else "ESCI DALLE CELLE: SCONFIGGI IL CARCERIERE (F5: SALTA LE CELLE)"
	var story_obj := Story.objective(self)
	if story_obj != "":
		return story_obj
	if journey_step() < JOURNEY_N:
		return journey_text()
	if Campaign.on(self):
		return Campaign.text(self)
	if guardians >= 3:
		return "ENTRA NELLA CRIPTA DEL SIGNORE (A NORD) E SCONFIGGILO"
	if not persist["bosses"].has("boss_wraith"):
		return "SCONFIGGI IL CUSTODE DEL CIMITERO (EST DEL VILLAGGIO)"
	if not persist["bosses"].has("boss_gargoyle"):
		return "OLTRE IL CANCELLO A EST: SCONFIGGI IL CUSTODE DELLA CATTEDRALE"
	return "ENTRA NELLE FORGE PROFONDE E SCONFIGGI L'ULTIMO CUSTODE"


## SEGRETI: tumuli di terra smossa con un debole bagliore, da scavare (ricompensa varia, a volte una brutta sorpresa)
func secret_chunk(key: Vector2i) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed * 31 + key.x * 7919 + key.y * 104729 + 55
	if rng.randf() >= 0.4:
		return
	var r0 := chunk_cells(key)
	for att in 12:
		var c := Vector2i(rng.randi_range(r0.position.x + 3, r0.end.x - 4), rng.randi_range(r0.position.y + 3, r0.end.y - 4))
		if not inb(c) or c.x < 10 or c.y < 10 or c.x > Game.MW - 10 or c.y > Game.MH - 10:
			continue
		if reach[idx(c)] != 1 or road[idx(c)] == 1 or cobble[idx(c)] == 1 or outside[idx(c)] == 1 or in_settlement(c):
			continue
		var pr := add_prop("dig", c)
		if pr == null:
			continue
		pr.spr.texture = Game.tex("grave_mound_%d" % rng.randi_range(0, 4))
		pr.spr.offset = Vector2(0, -4)
		pr.spr.modulate = Color(0.9, 0.95, 1.0)
		var l := Game.make_light(pr, Vector2(0, -4), Color(0.5, 0.9, 1.0), 0.45, 0.55)
		flick.append([l, 0.55, rng.randf() * 10.0])
		return


func add_item(id: String, n: int) -> bool:
	var have := int(player.items.get(id, 0))
	if have >= 9:
		return false
	player.items[id] = mini(9, have + n)
	belt_auto(id)
	if item_ids().size() == 1:
		player.item_sel = 0
	return true


## ogni tipo di luogo ha una ricompensa propria nello scrigno: vale la pena sceglierli
func poi_bonus(t: String, pos: Vector2) -> void:
	var bi: int = biome_at(int(pos.x / Game.TS), int(pos.y / Game.TS)) if area == "world" else 0
	var tier: int = int(Game.BIO[bi]["tier"])
	var txt := ""
	match t:
		"farm", "barn", "orchard", "mill":
			add_item("arrosto", 2)
			add_mat("erba", 4)
			txt = "DISPENSA: 2 ARROSTI E ERBE"
		"church", "family", "mounds", "hermit":
			add_item("infuso", 2)
			player.add_souls(120 + 80 * tier)
			txt = "OFFERTE DEI FEDELI: 2 INFUSI E ISTANTI"
		"altar", "obelisks", "witch":
			add_item("forza", 1)
			add_item("fuoco", 1)
			drop_relic(pos + Vector2(10, 8))
			txt = "RITO ANTICO: UNA RELIQUIA E DUE ELISIR"
		"bandits", "toll", "caravan", "crossroads":
			var n := int(randi_range(150, 300) * (1.0 + tier * 0.5))
			player.add_souls(n)
			drop_loot(pos + Vector2(0, 12), Rpg.make_weapon(clampi(tier / 2, 0, 2)))
			txt = "BOTTINO: %d ISTANTI E UN'ARMA" % n
		"tower", "gallows", "scarecrow":
			drop_loot(pos + Vector2(0, 12), Rpg.make_weapon(clampi(1 + tier / 3, 1, 2)))
			add_item("pelle", 1)
			txt = "ARSENALE: UN'ARMA SCELTA E UN TONICO"
		"cave", "quarry", "mine":
			add_mat("minerale", randi_range(5, 8))
			add_mat("osso", randi_range(3, 5))
			add_mat("pelle", 3)
			txt = "FILONE: MINERALE, OSSA E PELLI"
		"well", "ruin":
			grant_grace()
			txt = "BENEDIZIONE DEI SEPOLTI"
		_:
			add_item("pelle", 1)
			player.add_souls(100 + 60 * tier)
			txt = "PICCOLO TESORO"
	popup(pos + Vector2(0, -22), txt, Color(1.0, 0.9, 0.5))
	msg_t = 5.0


func dir_name(v: Vector2) -> String:
	var a := fposmod(rad_to_deg(atan2(v.y, v.x)) + 22.5, 360.0)
	return ["EST", "SUD-EST", "SUD", "SUD-OVEST", "OVEST", "NORD-OVEST", "NORD", "NORD-EST"][int(a / 45.0) % 8]


## una pagina di diario svela un luogo non ancora scoperto, oppure un tumulo luminoso vicino
func page_hint() -> String:
	if area != "world":
		return ""
	var best: Dictionary = {}
	var bd := 1e12
	for po in pois:
		if persist["opened"].has("poi:%d" % int(po["id"])):
			continue
		var d := cell_pos(po["cell"]).distance_to(player.position)
		if d > 340.0 and d < bd:
			bd = d
			best = po
	var digs: Array = []
	for p in props:
		if p.kind == "dig" and p.position.distance_to(player.position) < 900.0:
			digs.append(p)
	if not digs.is_empty() and (best.is_empty() or randf() < 0.4):
		var dp: Prop = digs[0]
		for p in digs:
			if p.position.distance_to(player.position) < dp.position.distance_to(player.position):
				dp = p
		return "  ...  Una luce azzurra brilla sotto la terra, a %s." % dir_name(dp.position - player.position)
	if not best.is_empty():
		mm_mark_poi(best["cell"])
		return "  ...  Segni sulla mappa: %s, a %s." % [str(best["n"]).to_upper(), dir_name(cell_pos(best["cell"]) - player.position)]
	return ""


func dig_up(p: Prop) -> void:
	props.erase(p)
	block.erase(p.cell)
	persist["broken"][key(p.cell)] = true
	var bi: int = biome[idx(p.cell)] if area == "world" else 0
	var tier: int = int(Game.BIO[bi]["tier"])
	var pos := p.position
	burst(pos, Color(0.55, 0.45, 0.35), 14, 40.0, 0.5)
	snd("page")
	p.queue_free()
	var r := randf()
	if r < 0.45:
		var n := int(randi_range(60, 180) * (1.0 + tier * 0.4))
		player.add_souls(n)
		popup(pos + Vector2(0, -16), "+%d ISTANTI" % n, Color(0.6, 1.0, 0.85))
		say("SOTTO LA TERRA: ISTANTI INTRAPPOLATI")
	elif r < 0.72:
		var mid: String = MAT_ORDER[randi() % 4]
		add_mat(mid, randi_range(3, 6))
		say("SOTTO LA TERRA: MATERIALI NASCOSTI")
	elif r < 0.85:
		drop_relic(pos + Vector2(0, 10))
		say("SOTTO LA TERRA: UNA RELIQUIA!")
	elif r < 0.93:
		drop_loot(pos + Vector2(0, 10), Rpg.make_weapon(clampi(tier / 2, 0, 2)))
		say("SOTTO LA TERRA: UN'ARMA DIMENTICATA")
	else:
		say("UNO SPIRITO INQUIETO SI RISVEGLIA!")
		var info := event_pool(p.cell)
		var pool: Array = info["pool"]
		for i in 2 + tier / 2:
			var c := event_cell(p.cell, 2, 4)
			if c.x >= 0:
				spawn_enemy(str(pool[randi() % pool.size()]), cell_pos(c), float(info["mult"]), false, info["tint"])
	save_game()


## EVENTI DEL MONDO: imboscate lungo il cammino e "luci nel buio" (tesoro sorvegliato da cercare)
var ev_t := 75.0
var ev_chest: Prop = null
var ev_pos := Vector2.ZERO
var ev_guards: Array = []


func event_cell(near: Vector2i, rmin: int, rmax: int) -> Vector2i:
	for att in 40:
		var a := randf() * TAU
		var c := near + Vector2i(Vector2.from_angle(a) * randf_range(rmin, rmax))
		if inb(c) and is_floor(c) and reach[idx(c)] == 1 and not block.has(c) and road[idx(c)] == 0 and outside[idx(c)] == 0 and not in_settlement(c):
			return c
	return Vector2i(-1, -1)


func event_pool(c: Vector2i) -> Dictionary:
	var bi: int = biome[idx(c)]
	var b: Dictionary = Game.BIO[bi]
	return {"pool": b["pool"], "mult": 1.0 + int(b["tier"]) * 0.38, "tint": b["tint"], "bi": bi, "tier": int(b["tier"])}


func event_ambush(pc: Vector2i) -> void:
	var info := event_pool(pc)
	var n := 3 + int(info["tier"]) / 2 + randi() % 2
	var pool: Array = info["pool"]
	var made := 0
	for i in n:
		var c := event_cell(pc, 7, 11)
		if c.x < 0:
			continue
		spawn_enemy(str(pool[randi() % pool.size()]), cell_pos(c), float(info["mult"]), randf() < 0.15, info["tint"])
		made += 1
	if made > 0:
		say("IMBOSCATA!")
		snd("hurt")
		shake(3.0)


func event_treasure(pc: Vector2i) -> void:
	var c := event_cell(pc, 26, 44)
	if c.x < 0:
		return
	ensure_area(cell_pos(c), 2)
	var sp := free_spot(c, Vector2i(1, 1))
	if sp.x < 0:
		return
	var ch := add_prop("chest", sp)
	if ch == null:
		return
	ch.rare = true
	ch.spr.modulate = Color(1.6, 1.3, 0.6)
	Game.make_light(ch, Vector2(0, -8), Color(1.0, 0.85, 0.4), 1.4, 0.9)
	ev_chest = ch
	ev_pos = ch.position
	ev_guards.clear()
	var info := event_pool(sp)
	var pool: Array = info["pool"]
	for i in 3 + int(info["tier"]) / 2:
		var gc := event_cell(sp, 2, 5)
		if gc.x >= 0:
			ev_guards.append(spawn_enemy(str(pool[randi() % pool.size()]), cell_pos(gc), float(info["mult"]) * 1.1, false, info["tint"]))
	var cp: Array = CHAMP_POOL[int(info["bi"])]
	if not cp.is_empty():
		var cc := event_cell(sp, 2, 4)
		if cc.x >= 0:
			ev_guards.append(spawn_enemy(str(cp[randi() % cp.size()]), cell_pos(cc), float(info["mult"]), false, Color.WHITE))
	say("UNA LUCE NEL BUIO, A %s: CHI LA VEGLIA?" % dir_hint(ev_pos))
	snd("page")


func world_event_update(dt: float) -> void:
	if side_scroll_active or Story.urgent(self):      # una missione di combattimento alla volta
		return
	if ev_chest != null and (not is_instance_valid(ev_chest) or ev_chest.opened or ev_chest.position.distance_to(player.position) > 1100.0):
		ev_chest = null
	ev_t -= dt
	if ev_t > 0.0 :
		return
	ev_t = randf_range(80.0, 140.0)
	var pc := Vector2i(floori(player.position.x / Game.TS), floori(player.position.y / Game.TS))
	if not inb(pc) or in_settlement(pc) or outside[idx(pc)] == 1:
		return
	for pr in props:
		if pr.kind == "bonfire" and pr.position.distance_to(player.position) < 150.0:
			return  # vicino a un accampamento si e' al sicuro
	if randf() < 0.55 or ev_chest != null:
		event_ambush(pc)
	else:
		event_treasure(pc)


## IL CAMMINO: catena di tappe guidate dopo le Celle (parlare, scoprire, liberare, crescere, raggiungere un luogo)
const JOURNEY_N := 11              # numero di tappe: la tabella e' in missions.gd


func journey_step() -> int:
	Missions.migrate(persist)
	if not persist.has("journey") and (persist["bosses"].has("boss_wraith") or guardians > 0):
		return JOURNEY_N  # salvataggi gia' avanzati: niente tappe iniziali
	return int(persist.get("journey", 0))


func journey_target() -> Variant:
	if journey_step() >= JOURNEY_N:
		return Campaign.target(self)
	return Missions.target(self)


func journey_text() -> String:
	return Missions.text(self)


## la demo si compila con la preset "Windows Demo" (funzione "demo"): finisce alla fine della fase 1
var demo_t0 := 0.0


func is_demo() -> bool:
	return OS.has_feature("demo") or OS.get_cmdline_user_args().has("--demo")


func demo_end() -> void:
	demo_t0 = Time.get_ticks_msec() / 1000.0
	state = "demo_end"
	fade.color.a = 0.0      # la scena della campana lascia il velo nero, che sta sopra l'HUD e coprirebbe scritta e immagini
	snd("level")


func journey_advance(msg: String, souls: int, relics: int, weapon: int) -> void:
	persist["journey"] = journey_step() + 1
	persist["journey_v"] = Missions.VERSION
	player.add_souls(souls)
	popup(player.position + Vector2(0, -22), "+%d ISTANTI" % souls, Color(0.6, 1.0, 0.85))
	for i in relics:
		drop_relic(player.position + Vector2(randf_range(-8, 8), 14))
	if weapon > 0:
		drop_loot(player.position + Vector2(10, 14), Rpg.make_weapon(weapon))
	say(msg)
	snd("level")
	burst(player.position, Color(1.0, 0.85, 0.4), 24, 60.0, 0.6)
	PlayLog.note(self, "tappa_chiusa")
	save_game()


func journey_update() -> void:
	# il grado di storia limita evocazioni e forgia; nelle prove da riga di comando resta tutto sbloccato
	Chrono.story_tier = 3 if testing else Missions.tier(self)
	Chrono.singularity = not testing and Story.sing(self) == 2
	PlayLog.tick(self, get_process_delta_time())
	if side_scroll_active:
		return
	if persist["bosses"].has("boss_jailer") and not NightDebt.active:      # di notte la storia tace
		if area == "world":
			StoryClock.start(self)      # gia' partito all'uscita dalle celle; serve ai salvataggi senza orologio
		Story.update(self, get_process_delta_time())
		StoryBeats.update(self, get_process_delta_time())
		if area == "world" and journey_step() >= JOURNEY_N:
			Campaign.update(self, get_process_delta_time())
		SvoltaCine.incontra(self)
		RampinoStoria.forse(self)
		if area == "world" and state == "play":
			(load("res://scripts/cane_cine.gd") as GDScript).forse(self)
		CuoreCarro.update(self, get_process_delta_time())
		if persist.has(Cargo.KEY) or Cargo.node != null or CuoreCarro.sveglio(self):
			Cargo.place(self, get_process_delta_time())
		if area != "world" and persist.has(Campaign.DEFENCE):
			Campaign._arm(self)      # in un interno il bastone piantato non si vede
	if journey_step() >= JOURNEY_N or area != "world" or not persist["bosses"].has("boss_jailer"):
		return
	Missions.update(self)


## la Radura Temporale come tappa della storia: si apre nel mondo, nel luogo scelto dalla missione
func start_story_clearing(centre: Vector2) -> void:
	player.position = centre
	_side_scroll_start("temporal_clearing")
	story_clearing = true
	# quello che le tracce hanno lasciato in mano
	if StoryBeats.prep(self, "fiala"):
		player.flasks = player.max_flasks + 1
	if StoryBeats.prep(self, "cronotone"):
		player.chrono = Chrono.MAX_E


func door_lock_msg(dest: String) -> String:
	if SealOne.door_open(self, dest):
		return ""      # Atto III: l'Archivio per le lenti, il Sanatorio col rampino
	if dest.begins_with("int|archive") and not persist["opened"].has("key:sigilli"):
		return "SERRATO: SERVE LA CHIAVE DEI SIGILLI"
	if dest.begins_with("int|sanatorium") and not persist["opened"].has("lever:sanat"):
		return "CANCELLI DI FERRO CHIUSI: CERCA UNA LEVA"
	return PaeseVivo.blocco(dest)      # di notte certe case sono chiuse a chiave


func make_room_for(name: String, c: Vector2i) -> Prop:
	var f := tex_fp(name)
	clear_rect(c + Vector2i(f.x / 2, f.y / 2), Vector2i(f.x / 2 + 3, f.y / 2 + 3))
	for dy in range(-3, f.y + 4):
		for dx in range(-3, f.x + 4):
			var cc := c + Vector2i(dx, dy)
			if inb(cc) and grid[idx(cc)] == 1:
				reach[idx(cc)] = 1
	var sp := free_spot(c, f)
	if sp.x < 0:
		return null
	return try_place(name, sp, true)


func place_landmarks() -> void:
	# Archivio dei Sigilli: nella palude, chiuso a chiave (la chiave e' nel Chiostro, a est)
	make_room_for("archive_top", SEEDS[3] + Vector2i(14, -18))
	# Sanatorio di Vetro: nelle terre della cattedrale, si apre con una leva nelle fonderie
	make_room_for("sanatorium_top", SEEDS[4] + Vector2i(-24, -26))
	var lv := free_spot(SEEDS[6] + Vector2i(24, -16), Vector2i(1, 1))
	if lv.x >= 0:
		clear_disc(lv, 2)
		add_prop("lever", lv)
	var kc := free_spot(SEEDS[4] + Vector2i(16, 10) + Vector2i(3, -4), Vector2i(1, 1))
	if kc.x >= 0:
		var kp := add_prop("key", kc)
		if kp != null:
			Game.make_light(kp, Vector2(0, -6), Color(1.0, 0.85, 0.4), 1.0, 0.9)


func qp() -> Dictionary:
	if not persist.has("quests"):
		persist["quests"] = {}
	return persist["quests"]


func quest_complete(qid: String) -> bool:
	var d: Dictionary = quest_defs[qid]
	var st: Dictionary = qp()[qid]
	return int(st["p"]) >= int(d["n"])


func quest_state(qid: String) -> String:
	if qid == "" or not quest_defs.has(qid):
		return "none"
	var q: Dictionary = qp()
	if not q.has(qid):
		return "new"
	if q[qid]["st"] == "done":
		return "done"
	return "ready" if quest_complete(qid) else "active"


func dir_hint(to: Vector2) -> String:
	var dv := to - player.position
	var a := fposmod(rad_to_deg(dv.angle()) + 22.5, 360.0)
	var names := ["EST", "SUD-EST", "SUD", "SUD-OVEST", "OVEST", "NORD-OVEST", "NORD", "NORD-EST"]
	return names[int(a / 45.0) % 8]


func quest_progress_text(qid: String) -> String:
	var d: Dictionary = quest_defs[qid]
	var st: Dictionary = qp()[qid]
	var t := str(d["txt"])
	match d["type"]:
		"hunt", "kill", "champ":
			return "%s  %d/%d" % [t, int(st["p"]), int(d["n"])]
		"fetch", "poi_fetch", "poi_find", "poi_clear":
			if area == "world":
				return "%s  (%s)" % [t, dir_hint(cell_pos(d["tcell"]))]
			return t
		"clear":
			if area == "world":
				return "%s  (%s)" % [t, dir_hint(d["tpos"])]
			return t
		"visit":
			for a in arenas:
				if a["def"]["id"] == d["target"] and area == "world":
					return "%s  (%s)" % [t, dir_hint(a["pos"])]
	return t


## gli avvisi degli incarichi non coprono la missione in corso
func quest_say(text: String) -> void:
	if not Story.urgent(self):
		say(text)


func quest_lines() -> Array:
	var out: Array = []
	if Story.urgent(self):
		return out
	var q: Dictionary = qp()
	for qid in q:
		if q[qid]["st"] == "active" and quest_defs.has(qid):
			var ready := quest_complete(qid)
			out.append(("FATTO - TORNA DA %s" % quest_defs[qid]["giver"]) if ready else quest_progress_text(qid))
	return out


func _mission_test_build_entries() -> void:
	mission_test_entries.clear()
	mission_test_entries.append({
		"kind": "mode",
		"id": "side_scroll",
		"label": "MODALITA - SCORRIMENTO LATERALE: LA VIA DELLA CENERE",
	})
	mission_test_entries.append({"kind": "mode", "id": "necro", "label": "INCANTESIMO - I CADUTI SI RIALZANO"})
	mission_test_entries.append({"kind": "mode", "id": "car_drive", "label": "MODALITA - GUIDA IN AUTO: BOMBARDA IL MONDO"})
	mission_test_entries.append({"kind": "mode", "id": "car_drive_time", "label": "MODALITA - GUIDA IN AUTO CON L'APPARECCHIO (RIAVVOLGIMENTO)"})
	mission_test_entries.append({"kind": "mode", "id": "ufo_flight", "label": "MODALITA - VOLO IN UFO: BOMBARDA IL MONDO"})
	mission_test_entries.append({"kind": "mode", "id": "ufo_flight_time", "label": "MODALITA - VOLO IN UFO CON L'APPARECCHIO (RIAVVOLGIMENTO)"})
	mission_test_entries.append({
		"kind": "mode",
		"id": "temporal_clearing",
		"label": "MODALITA - RADURA TEMPORALE: UFO E OGGETTI DAL FUTURO",
	})
	var qids: Array = quest_defs.keys()
	qids.sort()
	for qid in qids:
		var definition: Dictionary = quest_defs[qid]
		mission_test_entries.append({
			"kind": "quest",
			"id": str(qid),
			"label": "PAESANO - %s: %s" % [str(definition.get("giver", "PAESANO")).to_upper(), str(definition.get("txt", qid))],
		})
	mission_test_sel = clampi(mission_test_sel, 0, maxi(0, mission_test_entries.size() - 1))


func _debug_build_list() -> void:
	_mission_test_build_entries()
	debug_list = DebugMenu.build(self)
	# si riapre dove si era rimasti
	debug_row = DebugMenu.valida(self, debug_row)


func _debug_activate_mode(id: String) -> void:
	for index in mission_test_entries.size():
		var entry: Dictionary = mission_test_entries[index]
		if str(entry.get("kind", "")) == "mode" and str(entry.get("id", "")) == id:
			mission_test_sel = index
			_mission_test_launch_selected()
			return
	push_error("Modalita debug non trovata: %s" % id)


func _debug_clock(what: String) -> void:
	if what != "show":
		DebugFasi.inizia_prova(self)
	if what == "plus":
		StoryClock.jump(self, StoryClock.now(self) + 300.0)
	elif what != "show":
		StoryClock.jump(self, float(what) * 60.0)
	state = "play"
	say("OROLOGIO DELLA STORIA: %s  (TAPPA %d)" % [StoryClock.label(StoryClock.now(self)), journey_step() + 1])


## i modelli di personaggi, mostri e Gigowatt fuori dal gioco (modelli.gd)
func _models_action(what: String) -> void:
	Modelli.make_folders()
	match what:
		"cartella":
			OS.shell_open(Modelli.folder())
			say("CARTELLA DEI MODELLI APERTA")
		"esporta":
			if not skin is W3DSkin:
				say("ESPORTAZIONE DISPONIBILE SOLO NEL GIOCO IN 3D")
				return
			var res := Modelli.export_all(self)
			say("ESPORTATI %d MODELLI" % res[0] if res[1] == 0 else "ESPORTATI %d, FALLITI %d" % [res[0], res[1]])
			OS.shell_open(Modelli.folder())
		"ricarica":
			Modelli.forget()
			if skin is W3DSkin:      # le figure si ricostruiscono al fotogramma dopo
				var sk := skin as W3DSkin
				for id in sk.dyn.keys():
					if sk.dyn.has(id) and sk.dyn[id].get("node") is SideRigs.Rig:
						sk._drop_dyn(id)
			say("MODELLI RICARICATI")


func _debug_activate_function(action: String) -> void:
	if action.begins_with("ogg:"):      # si resta nel menu: la voce dice com'e' adesso
		DebugFasi.oggetto(self, action.substr(4))
		_debug_build_list()
		return
	if action.begins_with("porta:") or action.begins_with("regione:") or action.begins_with("arena:"):
		DebugFasi.vai(self, action.get_slice(":", 0), action.get_slice(":", 1))
		return
	if action == "partita:titolo":      # la partita salvata non e' stata toccata: CONTINUA la riprende
		debug_speed = 1.0
		Engine.time_scale = 1.0
		get_tree().reload_current_scene()
		return
	if action == "partita:tieni":
		state = "play"
		DebugFasi.tieni(self)
		say("QUESTA E' ORA LA PARTITA SALVATA")
		return
	if action == "partita:avanti":
		DebugFasi.chiudi_tappa(self)
		return
	if action == "tempo":      # la prova del tempo nel gioco vero (tempo.gd): la partita salvata non si tocca
		DebugFasi.inizia_prova(self)
		state = "play"
		Tempo.accendi(self)
		return
	if action.begins_with("modelli:"):
		state = "play"
		_models_action(action.trim_prefix("modelli:"))
		return
	if action == "scalata:lowpoly":
		state = "play"
		settings["gigowatt_lowpoly"] = not bool(settings.get("gigowatt_lowpoly", false))
		save_settings()
		say("GIGOWATT: " + ("LOWPOLY NITIDO" if settings["gigowatt_lowpoly"] else "GRAFICA PIXEL"))
		return
	if action == "scalata:campane":
		ClimbRules.bells_hit = not ClimbRules.bells_hit
		state = "play"
		say("SCALATA: LE CAMPANE %s I NEMICI" % ("TRAVOLGONO" if ClimbRules.bells_hit else "ATTRAVERSANO"))
		return
	if action.begins_with("meteo:"):
		state = "play"
		set_weather(action.substr(6))
		weather_t = 600.0
		weather_forced = true
		return
	if action.begins_with("morbida:"):
		state = "play"
		settings["morbida"] = int(action.substr(8)) % Materia.MORBIDEZZA.size()
		apply_settings()
		save_settings()
		say("GRAFICA: " + str(Materia.MORBIDEZZA[int(settings["morbida"])][0]) if int(settings["materia"]) == 1 else "LA MORBIDEZZA VALE SOLO CON LA GRAFICA NUOVA")
		return
	if action.begins_with("pixel:"):
		state = "play"
		settings["grana"] = int(action.substr(6)) % Materia.PIXEL.size()
		apply_settings()
		save_settings()
		say("PIXEL: " + str(Materia.PIXEL[int(settings["grana"])][0]) if int(settings["materia"]) == 1 else "I PIXEL VALGONO SOLO CON LA GRAFICA NUOVA")
		return
	if action == "clock:god":
		state = "play"
		debug_god = not debug_god
		if debug_god and player != null:
			player.hp = player.max_hp
		say("INVINCIBILE: " + ("SI" if debug_god else "NO"))
		return
	if action == "clock:veloce":
		state = "play"
		debug_speed = 1.0 if debug_speed > 1.0 else 4.0
		Engine.time_scale = debug_speed
		say("TEMPO DI GIOCO x%d" % int(debug_speed))
		return
	if action.begins_with("clock:"):
		_debug_clock(action.substr(6))
		return
	match action:
		"contorno":
			state = "play"
			settings["contorno"] = not bool(settings.get("contorno", false))
			save_settings()
			if skin is W3DSkin:
				(skin as W3DSkin).apply_contour()
			say("CONTORNO SCURO " + ("ACCESO" if settings["contorno"] else "SPENTO"))
		"fps":
			show_fps = not show_fps
			settings["fps"] = show_fps
			save_settings()
			say("CONTATORE FPS " + ("ATTIVO" if show_fps else "DISATTIVO"))
		"anni80":
			if not skin is W3DSkin or not (skin as W3DSkin).world_on:
				say("PROVA DISPONIBILE SOLO NEL MONDO APERTO")
				return
			state = "play"
			anni80_set(not Chrono.preview80)
		"fpv":
			if not skin is W3DSkin or not (skin as W3DSkin).world_on or ((skin as W3DSkin).ed != null and (skin as W3DSkin).ed.on):
				say("PRIMA PERSONA DISPONIBILE SOLO NEL MONDO APERTO")
				return
			state = "play"
			var sk := skin as W3DSkin
			sk.fpv_set(not sk.fpv)
		"char_mode":
			if not skin is W3DSkin:
				say("STILE PERSONAGGI NON DISPONIBILE")
				return
			(skin as W3DSkin).cycle_char_mode()
		"disegno_stile":
			if not skin is W3DSkin:
				say("STILE PERSONAGGI NON DISPONIBILE")
				return
			(skin as W3DSkin).cycle_disegno_stile()
		"disegno_contorno":
			if not skin is W3DSkin:
				say("CONTORNO PERSONAGGI NON DISPONIBILE")
				return
			(skin as W3DSkin).cycle_disegno_contorno()
		"cel_shading":
			settings["stile"] = 0 if int(settings.get("stile", 0)) == 1 else 1
			apply_settings()
			save_settings()
			say("CELL SHADING: " + ("SI" if int(settings["stile"]) == 1 else "NO"))
		"inquieto":
			settings["inquieto"] = not bool(settings.get("inquieto", true))
			apply_settings()
			save_settings()
			say("FIGURE INQUIETANTI: " + ("SI" if settings["inquieto"] else "NO"))
		"tratto":
			var tn: int = [0, 6, 7, 8].find(int(settings.get("tratto", 0)))
			settings["tratto"] = [0, 6, 7, 8][(tn + 1) % 4]
			apply_settings()
			save_settings()
			say("TRATTO A BOZZA: " + ["NO", "TEMPERA", "INCISA", "NUDA"][(tn + 1) % 4])
		"pennellata":
			settings["pennellata"] = (int(settings.get("pennellata", 0)) + 1) % 5
			apply_settings()
			save_settings()
			say("PENNELLATA: " + ["NO", "MORBIDO", "GOUACHE", "DENSO", "NOTTE GOTICA"][int(settings["pennellata"])])
		"tiltshift":
			settings["tiltshift"] = (int(settings.get("tiltshift", 0)) + 1) % 4
			apply_settings()
			save_settings()
			say("TILT-SHIFT: " + ["NO", "LEGGERO", "MEDIO", "FORTE"][int(settings["tiltshift"])])
		"disegno_oggetti":
			var on := float(RenderingServer.global_shader_parameter_get("disegno_oggetti")) < 0.5
			RenderingServer.global_shader_parameter_set("disegno_oggetti", 1.0 if on else 0.0)
			say("OGGETTI DISEGNATI: " + ("SI" if on else "NO"))
		"cupo":
			if not skin is W3DSkin or (skin as W3DSkin).weather3d == null:
				say("PROVA CUPO NON DISPONIBILE")
				return
			(skin as W3DSkin).weather3d.cycle_cupo()
		"fullscreen":
			var is_fullscreen := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			set_fullscreen(not is_fullscreen)
		"world_editor":
			if not skin is W3DSkin or not (skin as W3DSkin).world_on:
				say("EDITOR DEL MONDO NON DISPONIBILE")
				return
			state = "play"
			(skin as W3DSkin).ed.toggle()
		_:
			push_error("Azione debug funzione sconosciuta: %s" % action)


func mission_test_first() -> int:
	return clampi(mission_test_sel - 7, 0, maxi(0, mission_test_entries.size() - 9))


func _mission_test_copy(value: Variant) -> Variant:
	if value is Dictionary or value is Array:
		return value.duplicate(true)
	return value


func _mission_test_capture() -> Dictionary:
	var player_state := {}
	for property in ["lv", "souls", "rk", "attr", "kills", "wslots", "wcur", "spells", "known", "relics", "mats", "items", "armor", "brews", "bag", "belt", "relic_eq", "hp", "st", "mana", "focus", "position", "chrono", "pity", "buffs", "bval", "shield", "shield_t", "face", "aim_world", "flasks", "drink_t", "heavy_t", "atk_t", "atk_dur", "atk_cd", "combo", "combo_t", "dash_t", "dash_cd", "dash_dir", "inv", "spell_cd", "regen_t", "cast_t", "riposta_cd", "parry_t", "parry_cd", "veh", "z_index"]:
		player_state[property] = _mission_test_copy(player.get(property))
	return {
		"persist": persist.duplicate(true),
		"area": area,
		"position": player.position,
		"pages_found": pages_found,
		"elder_i": elder_i,
		"player": player_state,
		"zmode": player.zmode,
		"story_runner": Story.runner,
		"story_runner_done": Story.runner_done,
		"barn_runner": Story.barn_runner,
		"barn_t": Story.barn_t,
		"barn_horde_kills": Story.barn_horde_kills,
		"barn_horde_spawns": Story.barn_horde_spawns,
		"barn_wait": Story.barn_wait,
		"barn_runtime": Story.barn_runtime,
		"barn_prev_mode": Story.barn_prev_mode,
		"barn_prev_focus": Story.barn_prev_focus,
		"barn_prev_auto_fire": Story.barn_prev_auto_fire,
		"barn_prev_horde_age": Story.barn_prev_horde_age,
		"barn_prev_horde_t": Story.barn_prev_horde_t,
		"settings_auto_fire": bool(settings.get("auto_fire", false)),
		"run_mode": run_mode,
		"skin_fpv": bool((skin as W3DSkin).fpv) if skin is W3DSkin else false,
		"inv_open": inv_open,
	}


func _mission_test_restore() -> void:
	if not mission_test_active or mission_test_snapshot.is_empty():
		mission_test_pending.clear()
		return
	ufo_stop()
	_side_scroll_stop()
	var snapshot := mission_test_snapshot
	var previous_refs := [snapshot["story_runner"], snapshot["barn_runner"]]
	for current in [Story.runner, Story.barn_runner]:
		if current != null and is_instance_valid(current) and not previous_refs.has(current):
			current.queue_free()
	if str(mission_test_entry.get("id", "")) == "story:barn":
		clear_horde()
	persist = snapshot["persist"].duplicate(true)
	pages_found = int(snapshot["pages_found"])
	elder_i = int(snapshot["elder_i"])
	if area != str(snapshot["area"]):
		_do_change(str(snapshot["area"]))
	player.position = snapshot["position"]
	for property in snapshot["player"]:
		player.set(property, _mission_test_copy(snapshot["player"][property]))
	player.apply_stats()
	player.hp = minf(float(snapshot["player"]["hp"]), player.max_hp)
	player.st = minf(float(snapshot["player"]["st"]), player.max_st)
	player.mana = minf(float(snapshot["player"]["mana"]), player.max_mana)
	player.set_zmode(int(snapshot["zmode"]))
	player.update_wspr()
	player.cam.reset_smoothing()
	Story.runner = snapshot["story_runner"]
	Story.runner_done = bool(snapshot["story_runner_done"])
	Story.barn_runner = snapshot["barn_runner"]
	Story.barn_t = float(snapshot["barn_t"])
	Story.barn_horde_kills = int(snapshot["barn_horde_kills"])
	Story.barn_horde_spawns = int(snapshot["barn_horde_spawns"])
	Story.barn_wait = float(snapshot["barn_wait"])
	Story.barn_runtime = bool(snapshot["barn_runtime"])
	Story.barn_prev_mode = int(snapshot["barn_prev_mode"])
	Story.barn_prev_focus = float(snapshot["barn_prev_focus"])
	Story.barn_prev_auto_fire = bool(snapshot["barn_prev_auto_fire"])
	Story.barn_prev_horde_age = float(snapshot["barn_prev_horde_age"])
	Story.barn_prev_horde_t = float(snapshot["barn_prev_horde_t"])
	settings["auto_fire"] = bool(snapshot["settings_auto_fire"])
	run_mode = bool(snapshot["run_mode"])
	inv_open = bool(snapshot["inv_open"])
	if skin is W3DSkin and area == "world" and (skin as W3DSkin).world_on and bool(snapshot["skin_fpv"]) and not (skin as W3DSkin).fpv:
		(skin as W3DSkin).fpv_set(true)
	mission_test_active = false
	mission_test_pending.clear()
	mission_test_entry.clear()
	mission_test_snapshot.clear()


func _mission_test_begin_pending() -> void:
	if mission_test_pending.is_empty():
		return
	var entry := mission_test_pending
	mission_test_pending = {}
	if str(entry["kind"]) == "mode" and str(entry["id"]) == "necro":
		# la svolta si da' per vista e arrivano i morti da abbattere
		Story.flags(self)[SvoltaCine.FLAG] = true
		for i in 6:
			var corpse := spawn_enemy("zombie" if i % 2 == 0 else "skeleton", cell_pos(free_near(Vector2i((player.position / 16.0 + Vector2.from_angle(TAU * i / 6.0) * 5.0).floor()))), 1.0, false, Color.WHITE)
			Campaign.rouse(corpse)
		return
	elif str(entry["kind"]) == "mode" and str(entry["id"]) == "side_scroll":
		side_run_start()
		return
	elif str(entry["kind"]) == "mode" and (str(entry["id"]).begins_with("ufo_flight") or str(entry["id"]).begins_with("car_drive")):
		ufo_start(str(entry["id"]).ends_with("_time") or Story.has_chrono(self), str(entry["id"]).begins_with("car_drive"))
		return
	elif str(entry["kind"]) == "mode" and str(entry["id"]) == "temporal_clearing":
		story_clearing = false
		_side_scroll_start("temporal_clearing")
	else:
		var qid := str(entry["id"])
		if not quest_defs.has(qid):
			say("MISSIONE NON DISPONIBILE NEL MONDO ATTUALE")
			_mission_test_restore()
			return
		var definition: Dictionary = quest_defs[qid]
		persist["journey"] = JOURNEY_N
		persist["journey_v"] = Missions.VERSION
		Story.flags(self)[Story.INV] = true
		Story.flags(self).erase(Story.BARN_ASSAULT)
		qp().erase(qid)
		var giver: Villager = null
		for villager in villagers:
			if villager.qid == qid:
				giver = villager
				break
		if giver != null:
			player.position = giver.position + Vector2(0, 20)
		elif definition.get("center") is Vector2i:
			player.position = cell_pos(definition["center"])
		say("TEST MISSIONE: PARLA CON %s" % str(definition.get("giver", "IL PAESANO")))
	player.cam.reset_smoothing()


## il riquadro di gioco della radura temporale
func _side_scroll_frame_arena(start_position: Vector2) -> void:
	var arena_half_width := 18.0 * Game.TS
	side_scroll_start_x = maxf(15.0 * Game.TS, start_position.x - arena_half_width)
	side_scroll_goal_x = minf((Game.MW - 15.0) * Game.TS, start_position.x + arena_half_width)
	side_scroll_start_y = maxf(15.0 * Game.TS, start_position.y - arena_half_width)
	side_scroll_goal_y = minf((Game.MH - 15.0) * Game.TS, start_position.y + arena_half_width)
	player.position = _side_scroll_find_clear_position(start_position)


## lo scontro della radura temporale, oppure ("road") la strada vista di fianco di side_road.gd
func _side_scroll_start(mode: String = "temporal_clearing") -> void:
	var road := side_road      # la strada e' gia' pronta: fermare il resto non deve buttarla via
	side_road = null
	_side_scroll_stop()
	side_road = road
	var start_position := player.position
	temporal_clearing_restart_pending = false
	if mode == "temporal_clearing":
		temporal_clearing_restart_area = area
		temporal_clearing_restart_position = start_position
	if skin is W3DSkin and (skin as W3DSkin).fpv:
		(skin as W3DSkin).fpv_set(false)
	if not player.veh.is_empty():
		player.veh_exit(false)
	run_mode = false
	side_scroll_active = true
	side_scroll_mode = mode
	if mode == "temporal_clearing":
		_side_scroll_frame_arena(start_position)
	player.face = side_road.heading(side_road.s) if mode == "road" else Vector2.RIGHT
	player.aim_world = player.position + player.face * 80.0
	player.lock = null
	inv_open = false
	player.set_zmode(0)
	if skin is W3DSkin:
		(skin as W3DSkin).side_scroll_props_begin()
	side_scroll_spawn_t = 1.0
	side_scroll_spawn_count = 0
	if mode == "temporal_clearing":      # i modelli degli oggetti che cadono si costruiscono ora, non al primo che arriva (micro-blocchi)
		for dk in TEMPORAL_DROP_KINDS:
			if W3DChrono.has(str(dk)):
				W3DChrono.mesh(str(dk))
		for wk in TEMPORAL_WEAPONS.values():
			if W3DChrono.has(str(wk)):
				W3DChrono.mesh(str(wk))
	side_scroll_enemies.clear()
	side_scroll_drops.clear()
	side_scroll_ufo = null
	side_scroll_bubble = null
	side_scroll_ufo_t = 0.0
	side_scroll_temporal_shots.clear()
	side_scroll_laser_target = player.position / Game.TS
	side_scroll_laser_charge = 0.0
	side_scroll_laser_t = 0.0
	side_scroll_laser_cd = TEMPORAL_LASER_FIRST_DELAY
	side_scroll_laser_damage_cd = 0.0
	side_scroll_weapon_family = ""
	side_scroll_weapon_t = 0.0
	side_scroll_weapon_cd = 0.0
	side_scroll_ufo_hits = 0
	side_scroll_ufo_damage = 0
	side_scroll_ufo_escape_t = 0.0
	side_scroll_defeat_pending = false
	side_scroll_shots_left = 0
	side_scroll_flight = 0.0
	side_scroll_flight_phase = 0.0
	side_scroll_suspended_nodes.clear()
	var suspended_ids := {}
	for list in [enemies, villagers, allies, critters, pickups, props]:
		for node in list:
			if not is_instance_valid(node):
				continue
			var node_id: int = node.get_instance_id()
			if suspended_ids.has(node_id):
				continue
			suspended_ids[node_id] = true
			side_scroll_suspended_nodes.append({
				"node": node,
				"process": node.is_processing(),
				"physics": node.is_physics_processing(),
				"awake": bool(node.awake) if node is Enemy else false,
			})
			node.set_process(false)
			node.set_physics_process(false)
			if node is Enemy:
				node.awake = false
	if mode == "road":
		ensure_area(player.position, 2)
		player.cam.reset_smoothing()
		say(str(side_road.spec.get("nome", "LA VIA DELLA CENERE")))
		return
	var arena_center_x := (side_scroll_start_x + side_scroll_goal_x) * 0.5
	var arena_center_y := (side_scroll_start_y + side_scroll_goal_y) * 0.5
	side_scroll_temporal_center = Vector2(arena_center_x / Game.TS, arena_center_y / Game.TS)
	if skin is W3DSkin:
		var skin3d := skin as W3DSkin
		skin3d.side_scroll_temporal_begin(side_scroll_temporal_center)
		side_scroll_ufo = skin3d.side_scroll_temporal_ufo
		side_scroll_bubble = skin3d.side_scroll_temporal_bubble
	side_scroll_spawn_t = 1.8
	var intro_msg := "RADURA TEMPORALE: MUOVITI NELLA RADURA, SCHIVA LE CADUTE E USA LE ARMI CONTRO L'UFO"
	say(intro_msg)
	if _ufo_shows_enabled():
		(skin as W3DSkin).ufo_show_start("ufo_entrata", func(): say(intro_msg))
	player.cam.reset_smoothing()


## PROVA degli anni '80: il villaggio completo e due banditi armati ai suoi margini. Non si salva.
var anni80_foes: Array = []


func anni80_set(on: bool) -> void:
	Chrono.preview80 = on
	for e in anni80_foes:
		if is_instance_valid(e):
			enemies.erase(e)
			e.queue_free()
	anni80_foes.clear()
	if not on:
		say("PROVA ANNI 80 DISATTIVATA")
		return
	var village := cell_pos(SEEDS[0])
	if player.position.distance_to(village) > 40.0 * Game.TS:
		player.position = cell_pos(free_near(SEEDS[0] + Vector2i(0, 4)))
		ensure_area(player.position, 2)
		player.cam.reset_smoothing()
	for off in [Vector2i(24, 6), Vector2i(26, -3)]:
		var c := free_near(SEEDS[0] + off)
		var e := spawn_enemy("goblin", cell_pos(c), 1.0)
		e.arm_modern()
		anni80_foes.append(e)
	say("PROVA ANNI 80: IL VILLAGGIO E' CAMBIATO. A EST CI SONO DUE GOBLIN ARMATI")


## scorrimento laterale NEL mondo (side_road.gd): Kilgore percorre una strada vera, visto di fianco
func side_run_start(from_cells := 0.0, spec := {}) -> bool:
	_side_scroll_stop()
	ufo_stop()
	if area != "world" or not skin is W3DSkin or not (skin as W3DSkin).world_on:
		say("DISPONIBILE SOLO NEL MONDO APERTO")
		return false
	var road := SideRoad.new()
	var da := player.position
	if not road.setup(self, from_cells, spec):
		say("LA STRADA NON E' ANCORA PRONTA")
		return false
	# dall'alto al fianco senza stacco: la camera scende e gira mentre Kilgore raggiunge la strada
	if da.distance_to(player.position) < 9.0 * Game.TS and passaggi_enabled():
		(skin as W3DSkin).passaggio_inizia(da, null)
		player.position = da
	side_road = road
	_side_scroll_start("road")
	return true


## i passaggi morbidi di visuale; nelle prove solo con --passaggio
func passaggi_enabled() -> bool:
	return not testing or OS.get_cmdline_user_args().has("--passaggio")


func side_run_stop(won: bool) -> void:
	if side_road == null:
		return
	var done_text := str(side_road.spec.get("fine", "LA VIA DELLA CENERE E' PERCORSA"))
	var brawl: bool = side_road.spec.get("rissa", false)
	var arrivo := player.position
	if passaggi_enabled():      # e al ritorno la camera risale
		(skin as W3DSkin).passaggio_inizia(player.position, side_road)
	_side_scroll_stop()
	state = "play"
	# rientrando nel mondo un mostro puo' essere gia' addosso: un attimo di protezione per reagire
	player.inv = maxf(player.inv, 2.0)
	if mission_test_active:
		_mission_test_restore()
		say("PROVA TERMINATA: TUTTO E' TORNATO COM'ERA" if not won else done_text + " (PROVA TERMINATA)")
	elif won:
		say(done_text)
		if brawl:      # Tuono e' caduto: il cuore e' al ponte
			persist["tuono"] = true
			var s := Campaign.step(self)
			if str(s.get("tipo", "")) == "carico":
				player.position = Cargo.goal_pos(self, s)
				ensure_area(player.position, 2)
				player.cam.reset_smoothing()
				Cargo.deliver(self)
		else:
			Campaign.side_won(self, arrivo)


## volo in ufo: l'ufo siamo noi (ufo_flight.gd)
## la scalata del campanile provata dal menu debug: all'uscita tutto torna com'era
func climb_practice_start(section := 0) -> void:
	state = "play"
	var tower := ClimbTower.new()
	tower.practice = true
	tower.from_section = section
	vehicle_mission_start(tower)


func climb_practice_end(won: bool) -> void:
	ufo_stop()
	say("SCALATA COMPLETATA (PROVA)" if won else "PROVA TERMINATA: TUTTO E' TORNATO COM'ERA")


## guida, volo o scalata di una missione di storia (car_trip.gd, ufo_strike.gd, climb_tower.gd)
func vehicle_mission_start(mode) -> bool:
	return ufo_start(false, false, mode)


func ufo_start(with_device: bool, car := false, mission = null) -> bool:
	ufo_stop()
	if not skin is W3DSkin or not (skin as W3DSkin).world_on:
		say("DISPONIBILE SOLO NEL MONDO APERTO")
		return false
	_side_scroll_stop()
	if (skin as W3DSkin).fpv:
		(skin as W3DSkin).fpv_set(false)
	if not player.veh.is_empty():
		player.veh_exit(false)
	inv_open = false
	player.set_zmode(0)
	player.lock = null
	prompt = ""
	prompt2 = ""
	boss = null
	msg_t = 0.0
	ufo = mission if mission != null else (CarDrive.new() if car else UfoFlight.new())
	ufo.setup(self, with_device)
	add_child(ufo)
	return true


func ufo_stop() -> void:
	if ufo == null:
		return
	ufo.shutdown()
	ufo.queue_free()
	ufo = null


## in volo restano solo l'uscita e il menu debug: il resto dei tasti lo legge il volo stesso
func _ufo_input(ev: InputEvent) -> bool:
	if ufo == null or state != "play":
		return false
	var leave: bool = (ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE) \
			or (ev is InputEventJoypadButton and ev.pressed and ev.button_index in [JOY_BUTTON_START, JOY_BUTTON_BACK])
	# sulla torre ESC e START aprono la pausa (la scalata si ferma da sola); per scendere ci sono BACKSPACE e SELECT
	if ufo is ClimbTower:
		if (ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE) or (ev is InputEventJoypadButton and ev.pressed and ev.button_index == JOY_BUTTON_START):
			state = "pause"
			pause_sel = 0
			snd("page")
			return true
		leave = (ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_BACKSPACE) or (ev is InputEventJoypadButton and ev.pressed and ev.button_index == JOY_BUTTON_BACK)
	if leave:
		if ufo is ClimbTower:      # la scalata si chiude da sola: rimette a posto vita, fiale e posizione
			ufo.leave()
			return true
		if ufo is CarTrip or ufo is UfoStrike:      # missione di storia: si scende e si potra' risalire
			Campaign.trip_left(self, ufo.start_pos)
			return true
		if mission_test_active:
			_mission_test_restore()
		else:
			ufo_stop()
		say("PROVA TERMINATA: TUTTO E' TORNATO COM'ERA")
		return true
	return ev is InputEventKey or ev is InputEventJoypadButton or ev is InputEventMouseButton


## mira in prima persona contro l'ufo (tastiera e pad); sul touch resta il colpo automatico.
## Nelle prove automatiche si attiva solo con --ufofps.
func _ufo_aim_enabled() -> bool:
	if not skin is W3DSkin or DisplayServer.is_touchscreen_available():
		return false
	return not testing or OS.get_cmdline_user_args().has("--ufofps")


func _side_scroll_take_weapon(family: String) -> void:
	side_scroll_weapon_family = family
	side_scroll_weapon_t = TEMPORAL_AIM_WEAPON_TIME if _ufo_aim_enabled() else 12.0
	side_scroll_weapon_cd = 0.0
	side_scroll_shots_left = TEMPORAL_FPS_SHOTS if _ufo_aim_enabled() else 1
	var weapon_name: String = str(Rpg.FAM[family]["n"]).to_upper()
	if _ufo_aim_enabled():
		snd("cock")
		msg_t = 0.0
	else:
		say("ARMA TEMPORALE: %s - ATTACCA PER COLPIRE L'UFO" % weapon_name)


func _side_scroll_drop_weapon() -> void:
	side_scroll_weapon_t = 0.0
	side_scroll_weapon_family = ""
	side_scroll_shots_left = 0


## la prima persona per ora non e' libera: la comandano cutscene, scontri come quello con l'ufo e missioni apposite
func fpv_choice() -> bool:
	return (side_scroll_active and side_scroll_mode == "temporal_clearing") or Stealth.fpv_ok(self)


## prima persona e ritorno con un tasto solo, dove e' concessa: V sulla tastiera, L3 sul pad (rimappabili; F7 resta
## valido). Altrove il tasto non fa nulla; da una prima persona gia' attiva si esce sempre.
func _view_input(ev: InputEvent) -> bool:
	if state != "play" or inv_open or ufo != null or not ev.is_action_pressed("view"):
		return false
	var sk4 := skin as W3DSkin
	if sk4 == null or not sk4.world_on or not (sk4.fpv or fpv_choice()):
		return false
	if not sk4.ufo_show_active() and not (sk4.cine != null and sk4.cine.active):
		sk4.fpv_set(not sk4.fpv)
	return true


## tasto della visuale, secondo il dispositivo in uso
func view_key() -> String:
	return Keybinds.pad_text("view") if use_pad else Keybinds.key_text("view")


## mira manuale: scelta separata per pad (di norma attiva) e per mouse e tastiera
func manual_aim() -> bool:
	return bool(settings["aim_manual_pad" if use_pad else "aim_manual"])


## qualcosa sta per colpire l'eroe? (serve all'avviso "SPOSTATI!" mentre si mira)
func side_scroll_danger() -> bool:
	if not side_scroll_active or side_scroll_mode != "temporal_clearing" or player == null:
		return false
	var hp_ := player.position / Game.TS
	for drop in side_scroll_drops:
		var landed := bool(drop.get("landed", false))
		if bool(drop.get("is_weapon", false)) or (landed and not bool(drop.get("explosive", false))):
			continue
		if Vector2(drop["target"]).distance_to(hp_) < (3.1 if landed else 2.2):
			return true
	if side_scroll_laser_charge > 0.0 or side_scroll_laser_t > 0.0:
		return side_scroll_laser_target.distance_to(hp_) < 2.6
	return false


## l'ufo volteggia: piano quando si e' a mani vuote, in pieno quando si ha un'arma; ogni colpo subito lo agita di piu'
func _side_scroll_update_flight(dt: float) -> void:
	var want := 0.0
	if _ufo_aim_enabled():
		want = 1.0 if side_scroll_weapon_t > 0.0 else 0.4
	side_scroll_flight = move_toward(side_scroll_flight, want, dt * 0.45)
	side_scroll_flight_phase += dt * (1.0 + 0.055 * side_scroll_ufo_hits)


## colpo mirato: parte dagli occhi nella direzione dello sguardo e vola dritto
func _side_scroll_fire_aimed() -> void:
	var sk3 := skin as W3DSkin
	if not sk3.fpv:
		say("PER SPARARE ALL'UFO PASSA IN PRIMA PERSONA (%s)" % view_key())
		snd("cock")
		return
	var start: Vector3 = sk3.fp_muzzle()
	var dir: Vector3 = (sk3.fp_aim_point() - start).normalized()
	var shot_node := sk3.side_scroll_temporal_add_shot(side_scroll_weapon_family, start)
	if shot_node == null:
		return
	side_scroll_temporal_shots.append({"node": shot_node, "family": side_scroll_weapon_family, "aimed": true, "pos": start,
		"vel": dir * float(TEMPORAL_SHOT_SPEED.get(side_scroll_weapon_family, 40.0)), "t": 0.0})
	side_scroll_shots_left -= 1
	side_scroll_weapon_cd = 0.35
	snd("shot")
	shake(1.6)


## vola il colpo mirato; vero quando il colpo e' finito (a segno, a terra o perso in cielo)
func _side_scroll_update_aimed(shot: Dictionary, dt: float) -> bool:
	var sk3 := skin as W3DSkin
	var node: Node3D = shot["node"]
	shot["t"] = float(shot["t"]) + dt
	var from: Vector3 = shot["pos"]
	var to: Vector3 = from + (shot["vel"] as Vector3) * dt
	shot["pos"] = to
	sk3.side_scroll_temporal_update_shot(node, to, shot["vel"])
	var done := false
	if side_scroll_ufo_escape_t <= 0.0 and is_instance_valid(side_scroll_ufo):
		var u: Vector3 = side_scroll_ufo.position + Vector3(0, sk3.elev_at(side_scroll_ufo.position.x, side_scroll_ufo.position.z), 0)
		for i in 9:      # a passi: il colpo e' veloce e non deve attraversare l'ufo fra un fotogramma e l'altro
			var q := from.lerp(to, i / 8.0)
			var d := q - u
			if Vector3(d.x, d.y * TEMPORAL_UFO_HIT_FLAT, d.z).length() < TEMPORAL_UFO_HIT_RADIUS:
				sk3.side_scroll_temporal_impact(q)
				sk3.side_scroll_temporal_ufo_hurt()
				if side_scroll_shots_left <= 0:
					_side_scroll_drop_weapon()
				_side_scroll_register_ufo_hit(str(shot["family"]))
				done = true
				break
	if not done:
		var floor_y := sk3.elev_at(to.x, to.z) + 0.1
		if to.y <= floor_y:
			sk3.side_scroll_temporal_impact(Vector3(to.x, floor_y, to.z), 0.5)
			done = true
		elif float(shot["t"]) >= TEMPORAL_SHOT_LIFE:
			done = true
		if done and side_scroll_ufo_escape_t <= 0.0:
			if side_scroll_shots_left <= 0 and side_scroll_weapon_t > 0.0:
				_side_scroll_drop_weapon()
				say("MANCATO! COLPI FINITI: CERCA UN'ALTRA ARMA")
			else:
				say("MANCATO! ANTICIPA IL SUO MOVIMENTO")
	if done:
		sk3.side_scroll_temporal_remove_shot(node)
		if side_scroll_shots_left <= 0 and side_scroll_weapon_t > 0.0:
			_side_scroll_drop_weapon()
	return done


## le cutscene di entrata e uscita dell'ufo: sempre in gioco; nelle prove automatiche solo con --ufoshow
func _ufo_shows_enabled() -> bool:
	return skin is W3DSkin and (not testing or OS.get_cmdline_user_args().has("--ufoshow"))


## l'ufo e' stato sconfitto: via tutto cio' che e' in volo, poi la scena della sua scomparsa
func _side_scroll_begin_defeat() -> void:
	side_scroll_defeat_pending = false
	_side_scroll_cancel_laser()
	for index in range(side_scroll_drops.size() - 1, -1, -1):
		_side_scroll_remove_drop(index)
	for shot in side_scroll_temporal_shots:
		(skin as W3DSkin).side_scroll_temporal_remove_shot(shot.get("node"))
	side_scroll_temporal_shots.clear()
	_side_scroll_end_aim()
	if not (skin as W3DSkin).ufo_show_start("ufo_uscita", _side_scroll_victory):
		_side_scroll_victory()


func _side_scroll_end_aim() -> void:
	if skin is W3DSkin and (skin as W3DSkin).fpv:
		(skin as W3DSkin).fpv_set(false)
	if side_scroll_aim_fx != null and is_instance_valid(side_scroll_aim_fx):
		side_scroll_aim_fx.queue_free()
	side_scroll_aim_fx = null


func _side_scroll_victory() -> void:
	_side_scroll_stop()
	if story_clearing:
		story_clearing = false
		Story.flags(self)["radura_done"] = true
		save_game()
	if mission_test_active:
		_mission_test_restore()
	say("L'UFO E' FUGGITO")


func _try_restart_temporal_clearing() -> bool:
	if not temporal_clearing_restart_pending or side_scroll_active or state != "play" or area != temporal_clearing_restart_area or player == null:
		return false
	if player.position.distance_to(temporal_clearing_restart_position) > TEMPORAL_CLEARING_RESTART_RADIUS:
		return false
	_side_scroll_start("temporal_clearing")
	return true


func _side_scroll_reset_temporal_clearing_after_death() -> bool:
	if side_scroll_mode != "temporal_clearing":
		return false
	temporal_clearing_restart_pending = true
	_side_scroll_stop()
	return true


func _side_scroll_find_clear_position(origin: Vector2) -> Vector2:
	if not skin is W3DSkin:
		return origin
	var skin3d := skin as W3DSkin
	var clamped_origin := origin.clamp(
		Vector2(side_scroll_start_x + player.radius, side_scroll_start_y + player.radius),
		Vector2(side_scroll_goal_x - player.radius, side_scroll_goal_y - player.radius)
	)
	if skin3d.world_free(clamped_origin, player.radius):
		return clamped_origin
	for ring in range(1, 21):
		for i in 16:
			var candidate := clamped_origin + Vector2.from_angle(float(i) * TAU / 16.0) * float(ring * 8)
			candidate = candidate.clamp(
				Vector2(side_scroll_start_x + player.radius, side_scroll_start_y + player.radius),
				Vector2(side_scroll_goal_x - player.radius, side_scroll_goal_y - player.radius)
			)
			if skin3d.world_free(candidate, player.radius):
				return candidate
	return clamped_origin


func _side_scroll_pick_impact_target() -> Vector2:
	var min_pos := Vector2(side_scroll_start_x + 32.0, side_scroll_start_y + 32.0) / Game.TS
	var max_pos := Vector2(side_scroll_goal_x - 32.0, side_scroll_goal_y - 32.0) / Game.TS
	var player_pos := player.position / Game.TS
	var skin3d := skin as W3DSkin
	for attempt in 14:
		var angle := randf_range(0.0, TAU)
		var distance := randf_range(3.0, 8.0)
		var candidate := (player_pos + Vector2.from_angle(angle) * distance).clamp(min_pos, max_pos)
		var too_close := false
		for existing in side_scroll_drops:
			if not bool(existing.get("landed", false)) and Vector2(existing.get("target", Vector2.ZERO)).distance_to(candidate) < 2.8:
				too_close = true
				break
		if too_close or not skin3d.world_free(candidate * Game.TS, player.radius + 8.0):
			continue
		var start_ground: float = skin3d.elev_at(side_scroll_temporal_center.x, side_scroll_temporal_center.y)
		var target_ground: float = skin3d.elev_at(candidate.x, candidate.y)
		var fall_height: float = start_ground + W3DSkin.TEMPORAL_UFO_HEIGHT - target_ground - 0.45
		if fall_height >= 2.0:
			return candidate
	return player_pos


func _side_scroll_spawn_drop(force_kind: String = "") -> void:
	if not is_instance_valid(side_scroll_ufo) or not (skin is W3DSkin):
		return
	var is_weapon := false
	var weapon_family := ""
	var kind := force_kind
	if force_kind.is_empty():
		kind = TEMPORAL_DROP_KINDS[randi() % TEMPORAL_DROP_KINDS.size()]
		if randf() < 0.18:
			is_weapon = true
			weapon_family = TEMPORAL_WEAPONS.keys()[randi() % TEMPORAL_WEAPONS.size()]
			kind = TEMPORAL_WEAPONS[weapon_family]
	var target: Vector2 = _side_scroll_pick_impact_target()
	var drop_visuals: Dictionary = (skin as W3DSkin).side_scroll_temporal_add_drop(kind, target, is_weapon)
	var visual: Node3D = drop_visuals.get("visual")
	var shadow: Node3D = drop_visuals.get("shadow")
	var bubble: Node3D = drop_visuals.get("bubble")
	if visual == null or shadow == null or bubble == null:
		return
	visual.scale = Vector3.ZERO
	var ufo_xz := Vector2(side_scroll_ufo.position.x, side_scroll_ufo.position.z)
	visual.position = Vector3(ufo_xz.x, W3DSkin.TEMPORAL_UFO_HEIGHT - TEMPORAL_DROP_BELOW_UFO, ufo_xz.y)
	var start_ground := (skin as W3DSkin).elev_at(side_scroll_temporal_center.x, side_scroll_temporal_center.y)
	var target_ground := (skin as W3DSkin).elev_at(target.x, target.y)
	var gravity := 14.0
	var fall_height := maxf(2.0, start_ground + W3DSkin.TEMPORAL_UFO_HEIGHT - TEMPORAL_DROP_BELOW_UFO - target_ground - 0.45)
	side_scroll_drops.append({
		"node": visual,
		"shadow": shadow,
		"bubble": bubble,
		"kind": kind,
		"weapon_family": weapon_family,
		"is_weapon": is_weapon,
		"start": ufo_xz,
		"target": target,
		"start_world_y": start_ground + W3DSkin.TEMPORAL_UFO_HEIGHT - TEMPORAL_DROP_BELOW_UFO,
		"start_ground_y": start_ground,
		"target_ground_y": target_ground,
		"gravity": gravity,
		"flight_time": sqrt(2.0 * fall_height / gravity),
		"flight_t": 0.0,
		"materialize_t": 0.0,
		"materialize_duration": TEMPORAL_MATERIALIZE_DURATION,
		"scale": 0.7 if is_weapon else (0.95 if kind in ["drone", "golem"] else 1.25),
		"radius": 24.0,
		"landed": false,
		"age": 0.0,
		"explosive": not is_weapon and kind in TEMPORAL_EXPLOSIVE_KINDS,
		"fuse": randf_range(0.9, 1.3) if not is_weapon and kind in TEMPORAL_EXPLOSIVE_KINDS else 0.0,
	})
	side_scroll_spawn_count += 1


func _side_scroll_spawn_wave() -> int:
	var count := randi_range(2, 4)
	for _i in count:
		_side_scroll_spawn_drop()
	snd2("ufo_materializza", "")
	return count


func _side_scroll_temporal_wave_interval_bounds(hit_count: int) -> Vector2:
	var escalation := mini(floori(float(maxi(hit_count, 0)) / 2.0), 3)
	var interval_min := maxf(1.0, 2.5 - escalation * 0.5)
	var interval_max := maxf(interval_min + 0.25, 3.2 - escalation * 0.55)
	return Vector2(interval_min, interval_max)


func _side_scroll_remove_drop(index: int) -> void:
	var drop: Dictionary = side_scroll_drops[index]
	var visual = drop.get("node")
	var shadow = drop.get("shadow")
	if skin is W3DSkin:
		(skin as W3DSkin).side_scroll_temporal_remove_drop(visual, shadow, drop.get("bubble"))
	side_scroll_drops.remove_at(index)


func _side_scroll_update_temporal(dt: float) -> void:
	side_scroll_ufo_t += dt
	if side_scroll_weapon_t > 0.0:
		side_scroll_weapon_t = maxf(0.0, side_scroll_weapon_t - dt)
		if side_scroll_weapon_t <= 0.0:
			side_scroll_weapon_family = ""
			side_scroll_shots_left = 0
			say("L'ARMA TEMPORALE SI E' ESAURITA")
	side_scroll_weapon_cd = maxf(0.0, side_scroll_weapon_cd - dt)
	if side_scroll_ufo_escape_t > 0.0:
		side_scroll_ufo_escape_t = maxf(0.0, side_scroll_ufo_escape_t - dt)
		if skin is W3DSkin:
			var escape_progress := 1.0 - side_scroll_ufo_escape_t / TEMPORAL_UFO_ESCAPE_DURATION
			(skin as W3DSkin).side_scroll_temporal_update(side_scroll_ufo_t, true, escape_progress)
		if side_scroll_ufo_escape_t <= 0.0:
			_side_scroll_victory()
			return
	elif skin is W3DSkin:
		_side_scroll_update_flight(dt)
		(skin as W3DSkin).side_scroll_temporal_update(side_scroll_ufo_t, false, 0.0, side_scroll_flight, side_scroll_flight_phase)
	if _ufo_aim_enabled():
		if side_scroll_aim_fx == null or not is_instance_valid(side_scroll_aim_fx):
			side_scroll_aim_fx = UfoAimFx.new()
			side_scroll_aim_fx.main = self
			add_child(side_scroll_aim_fx)
	_side_scroll_update_laser(dt)
	if side_scroll_ufo_escape_t <= 0.0:
		side_scroll_spawn_t -= dt
		if side_scroll_spawn_t <= 0.0:
			_side_scroll_spawn_wave()
			var wave_interval := _side_scroll_temporal_wave_interval_bounds(side_scroll_ufo_hits)
			side_scroll_spawn_t = randf_range(wave_interval.x, wave_interval.y)
	for index in range(side_scroll_drops.size() - 1, -1, -1):
		var drop: Dictionary = side_scroll_drops[index]
		var visual = drop.get("node")
		if visual == null or not is_instance_valid(visual):
			_side_scroll_remove_drop(index)
			continue
		drop["age"] = float(drop["age"]) + dt
		if bool(drop["landed"]):
			var landed_target: Vector2 = drop["target"]
			if bool(drop.get("is_weapon", false)):
				var weapon_target: Vector2 = landed_target * Game.TS
				if player.position.distance_to(weapon_target) < player.radius + 22.0:
					_side_scroll_take_weapon(str(drop["weapon_family"]))
					_side_scroll_remove_drop(index)
					continue
				if float(drop["age"]) > 12.0:
					_side_scroll_remove_drop(index)
					continue
			elif bool(drop.get("explosive", false)):
				var fuse_progress := clampf(float(drop["age"]) / maxf(float(drop["fuse"]), 0.01), 0.0, 1.0)
				if skin is W3DSkin:
					(skin as W3DSkin).side_scroll_temporal_update_shadow(drop["shadow"], landed_target, 0.55 + fuse_progress * 0.45, side_scroll_ufo_t * lerpf(1.0, 2.8, fuse_progress))
				visual.scale = Vector3.ONE * float(drop["scale"]) * (1.0 + sin(float(drop["age"]) * lerpf(10.0, 24.0, fuse_progress)) * 0.08 * fuse_progress)
				if fuse_progress >= 1.0:
					var explosion_position := Vector3(landed_target.x, float(drop["target_ground_y"]) + 0.45, landed_target.y)
					if skin is W3DSkin:
						(skin as W3DSkin).side_scroll_temporal_impact(explosion_position, 0.8)
					var impact_position := landed_target * Game.TS
					if player.position.distance_to(impact_position) < player.radius + 42.0:
						player.hurt(26.0, (player.position - impact_position).normalized())
					burst(impact_position, Color(1.0, 0.48, 0.16), 18, 56.0, 0.45)
					snd2("ufo_esplosione", "slam")
					_side_scroll_remove_drop(index)
			elif float(drop["age"]) > 4.0:
				_side_scroll_remove_drop(index)
			continue
		drop["materialize_t"] = float(drop["materialize_t"]) + dt
		var materialize_duration := float(drop["materialize_duration"])
		var target: Vector2 = drop["target"]
		var warning_progress := clampf(float(drop["materialize_t"]) / materialize_duration, 0.0, 1.0)
		if skin is W3DSkin:
			(skin as W3DSkin).side_scroll_temporal_update_shadow(drop["shadow"], target, warning_progress, side_scroll_ufo_t)
		if float(drop["materialize_t"]) < materialize_duration:
			var materialize := clampf(float(drop["materialize_t"]) / materialize_duration, 0.0, 1.0)
			var start: Vector2 = drop["start"]
			visual.position = Vector3(start.x, float(drop["start_world_y"]) - float(drop["start_ground_y"]), start.y)
			visual.scale = Vector3.ONE * float(drop["scale"]) * smoothstep(0.12, 0.82, materialize)
			visual.rotation.y = side_scroll_ufo_t * 1.6
			var grow := 1.0 - pow(1.0 - clampf(materialize / 0.62, 0.0, 1.0), 3.0)
			var close := clampf((materialize - 0.72) / 0.28, 0.0, 1.0)
			var bubble_radius := 1.45 * grow * (1.0 - 0.85 * close * close)
			if skin is W3DSkin:
				var bubble_position: Vector3 = visual.position + Vector3(0.0, float(drop["start_ground_y"]), 0.0)
				(skin as W3DSkin).side_scroll_temporal_update_bubble(drop["bubble"], bubble_position, bubble_radius, side_scroll_ufo_t, true)
			continue
		if skin is W3DSkin:
			(skin as W3DSkin).side_scroll_temporal_update_bubble(drop["bubble"], visual.position, 0.0, side_scroll_ufo_t, false)
		drop["flight_t"] = float(drop["flight_t"]) + dt
		var flight_t := minf(float(drop["flight_t"]), float(drop["flight_time"]))
		var progress := clampf(flight_t / float(drop["flight_time"]), 0.0, 1.0)
		var start: Vector2 = drop["start"]
		var flight_position := start.lerp(target, progress)
		var world_height := float(drop["start_world_y"]) - 0.5 * float(drop["gravity"]) * flight_t * flight_t
		var ground_height := (skin as W3DSkin).elev_at(flight_position.x, flight_position.y)
		visual.position = Vector3(flight_position.x, world_height - ground_height, flight_position.y)
		visual.scale = Vector3.ONE * float(drop["scale"])
		visual.rotation += Vector3(dt * 2.5, dt * 3.2, dt * 1.8)
		if progress >= 1.0:
			visual.position = Vector3(target.x, 0.45, target.y)
			visual.rotation.x = 0.0
			visual.rotation.z = 0.0
			drop["landed"] = true
			drop["age"] = 0.0
			if skin is W3DSkin:
				(skin as W3DSkin).side_scroll_temporal_update_shadow(drop["shadow"], target, 0.0, side_scroll_ufo_t)
			var impact_position := target * Game.TS
			if bool(drop.get("is_weapon", false)):
				if player.position.distance_to(impact_position) < player.radius + 22.0:
					_side_scroll_take_weapon(str(drop["weapon_family"]))
					_side_scroll_remove_drop(index)
			else:
				burst(impact_position, Color(0.5, 0.85, 1.0), 8, 32.0, 0.25)
				snd2("ufo_impatto", "slam")
				if not bool(drop.get("explosive", false)) and player.position.distance_to(impact_position) < player.radius + float(drop["radius"]):
					player.hurt(14.0, (player.position - impact_position).normalized())
	for index in range(side_scroll_temporal_shots.size() - 1, -1, -1):
		var shot: Dictionary = side_scroll_temporal_shots[index]
		var shot_node: Node3D = shot.get("node")
		if not is_instance_valid(shot_node):
			side_scroll_temporal_shots.remove_at(index)
			continue
		if bool(shot.get("aimed", false)):
			if _side_scroll_update_aimed(shot, dt):
				side_scroll_temporal_shots.remove_at(index)
			continue
		shot["t"] = float(shot["t"]) + dt
		var progress := clampf(float(shot["t"]) / float(shot["duration"]), 0.0, 1.0)
		var start: Vector3 = shot["start"]
		var target: Vector3 = shot["target"]
		var shot_pos := start.lerp(target, progress) + Vector3(0, sin(progress * PI) * 1.8, 0)
		if skin is W3DSkin:
			(skin as W3DSkin).side_scroll_temporal_update_shot(shot_node, shot_pos, target - start)
		if progress >= 1.0:
			if skin is W3DSkin:
				(skin as W3DSkin).side_scroll_temporal_impact(target)
			if side_scroll_ufo_escape_t <= 0.0:
				_side_scroll_register_ufo_hit(str(shot["family"]))
			if skin is W3DSkin:
				(skin as W3DSkin).side_scroll_temporal_remove_shot(shot_node)
			side_scroll_temporal_shots.remove_at(index)
	if side_scroll_defeat_pending:
		_side_scroll_begin_defeat()


func _side_scroll_cancel_laser() -> void:
	side_scroll_laser_charge = 0.0
	side_scroll_laser_t = 0.0
	side_scroll_laser_damage_cd = 0.0
	side_scroll_laser_cd = TEMPORAL_LASER_COOLDOWN
	if skin is W3DSkin:
		(skin as W3DSkin).side_scroll_temporal_hide_laser()


func _side_scroll_update_laser(dt: float) -> void:
	if not is_instance_valid(side_scroll_ufo) or not (skin is W3DSkin):
		return
	if side_scroll_ufo_escape_t > 0.0:
		_side_scroll_cancel_laser()
		return
	var hero_target := player.position / Game.TS
	var bounds_min := Vector2(side_scroll_start_x, side_scroll_start_y) / Game.TS
	var bounds_max := Vector2(side_scroll_goal_x, side_scroll_goal_y) / Game.TS
	if side_scroll_laser_charge > 0.0:
		side_scroll_laser_target = side_scroll_laser_target.move_toward(hero_target, TEMPORAL_LASER_TRACK_SPEED * 0.45 * dt).clamp(bounds_min, bounds_max)
		side_scroll_laser_charge = maxf(0.0, side_scroll_laser_charge - dt)
		if side_scroll_laser_charge <= 0.0:
			side_scroll_laser_t = TEMPORAL_LASER_DURATION
			side_scroll_laser_damage_cd = 0.0
			snd2("ufo_laser", "laser")
	elif side_scroll_laser_t > 0.0:
		side_scroll_laser_t = maxf(0.0, side_scroll_laser_t - dt)
		side_scroll_laser_target = side_scroll_laser_target.move_toward(hero_target, TEMPORAL_LASER_TRACK_SPEED * dt).clamp(bounds_min, bounds_max)
		side_scroll_laser_damage_cd = maxf(0.0, side_scroll_laser_damage_cd - dt)
		var hit_radius := player.radius / Game.TS + 0.65
		if side_scroll_laser_damage_cd <= 0.0 and side_scroll_laser_target.distance_to(hero_target) <= hit_radius:
			var impact_position := side_scroll_laser_target * Game.TS
			player.hurt(8.0 * (0.65 if story_clearing and StoryBeats.prep(self, "scudo") else 1.0), (player.position - impact_position).normalized())
			burst(impact_position, Color(0.4, 0.9, 1.0), 8, 38.0, 0.3)
			side_scroll_laser_damage_cd = TEMPORAL_LASER_DAMAGE_INTERVAL
		if side_scroll_laser_t <= 0.0:
			side_scroll_laser_cd = TEMPORAL_LASER_COOLDOWN
	else:
		side_scroll_laser_cd = maxf(0.0, side_scroll_laser_cd - dt)
		if side_scroll_laser_cd <= 0.0:
			side_scroll_laser_target = hero_target
			side_scroll_laser_charge = TEMPORAL_LASER_CHARGE_DURATION
			side_scroll_laser_damage_cd = 0.0
			say("L'UFO CARICA IL LASER: SPOSTATI!")
			snd2("ufo_carica_laser", "laser_charge")
	var charging := side_scroll_laser_charge > 0.0
	var active := side_scroll_laser_t > 0.0
	if not charging and not active:
		(skin as W3DSkin).side_scroll_temporal_hide_laser()
		return
	var ground := (skin as W3DSkin).elev_at(side_scroll_laser_target.x, side_scroll_laser_target.y)
	var impact := Vector3(side_scroll_laser_target.x, ground + 0.12, side_scroll_laser_target.y)
	var charge_progress := 1.0 - side_scroll_laser_charge / TEMPORAL_LASER_CHARGE_DURATION if charging else 1.0
	(skin as W3DSkin).side_scroll_temporal_update_laser(side_scroll_ufo.position, impact, side_scroll_ufo_t, charge_progress, active)


func _side_scroll_fire_temporal_weapon() -> void:
	if side_scroll_ufo_escape_t > 0.0 or side_scroll_weapon_t <= 0.0 or side_scroll_weapon_family.is_empty() or side_scroll_weapon_cd > 0.0 or not side_scroll_temporal_shots.is_empty() or not is_instance_valid(side_scroll_ufo) or not (skin is W3DSkin):
		return
	if _ufo_aim_enabled():
		_side_scroll_fire_aimed()
		return
	var family := side_scroll_weapon_family
	var start_x := player.position.x / Game.TS
	var start_z := player.position.y / Game.TS
	var start := Vector3(start_x, (skin as W3DSkin).elev_at(start_x, start_z) + 0.8, start_z)
	var target := side_scroll_ufo.position
	var shot_node := (skin as W3DSkin).side_scroll_temporal_add_shot(family, start)
	if shot_node == null:
		return
	var projectile_speed := 20.0 if family == "rocket" else (25.0 if family == "shotgun" else 30.0)
	side_scroll_temporal_shots.append({
		"node": shot_node,
		"family": family,
		"start": start,
		"target": target,
		"t": 0.0,
		"duration": start.distance_to(target) / projectile_speed,
	})
	side_scroll_weapon_cd = 0.0
	_side_scroll_drop_weapon()
	snd("swing")


## quanto e' danneggiato l'ufo, da 0 a 1
func ufo_damage_frac() -> float:
	return clampf(float(side_scroll_ufo_damage) / float(TEMPORAL_UFO_HITS_TO_ESCAPE * TEMPORAL_FULL_HIT), 0.0, 1.0)


func _side_scroll_register_ufo_hit(family: String = "rocket") -> void:
	if side_scroll_ufo_escape_t > 0.0 or side_scroll_ufo_hits >= TEMPORAL_UFO_HITS_TO_ESCAPE:
		return
	snd2("ufo_colpito", "")
	var before := side_scroll_ufo_hits
	side_scroll_ufo_damage = mini(side_scroll_ufo_damage + int(TEMPORAL_DAMAGE.get(family, TEMPORAL_FULL_HIT)), TEMPORAL_UFO_HITS_TO_ESCAPE * TEMPORAL_FULL_HIT)
	side_scroll_ufo_hits = side_scroll_ufo_damage / TEMPORAL_FULL_HIT
	if side_scroll_ufo_hits >= TEMPORAL_UFO_HITS_TO_ESCAPE:
		side_scroll_ufo_escape_t = TEMPORAL_UFO_ESCAPE_DURATION
		side_scroll_spawn_t = INF
		side_scroll_defeat_pending = _ufo_shows_enabled()
		snd2("ufo_fuga", "")
		say("UFO COLPITO! SI DA' ALLA FUGA")
	else:
		if side_scroll_ufo_hits != before and side_scroll_ufo_hits % 2 == 0:
			var wave_interval := _side_scroll_temporal_wave_interval_bounds(side_scroll_ufo_hits)
			side_scroll_spawn_t = minf(side_scroll_spawn_t, randf_range(wave_interval.x, wave_interval.y))


func _side_scroll_update(dt: float) -> void:
	if not side_scroll_active or state != "play":
		return
	if side_road != null:
		side_road.update(dt)
		return
	_side_scroll_update_temporal(dt)


func _side_scroll_stop() -> void:
	if side_scroll_active:
		_side_scroll_end_aim()
		side_scroll_active = false
	side_scroll_mode = ""
	if side_road != null:      # si torna dove si era
		side_road.shutdown(skin as W3DSkin)
		player.position = side_road.home
		player.face = side_road.home_face
		for key in side_road.home_vitals:
			player.set(key, side_road.home_vitals[key])
		player.inv = 1.0
		player.atk_t = 0.0
		player.atk_cd = 0.0
		player.dash_t = 0.0
		player.heavy_t = 0.0
		player.drink_t = 0.0
		player.slow_t = 0.0
		player.kb = Vector2.ZERO
		player.spr.visible = true
		side_road = null
		ensure_area(player.position, 2)
		player.cam.reset_smoothing()
	if skin is W3DSkin:
		var skin3d := skin as W3DSkin
		skin3d.side_scroll_props_restore()
		skin3d.side_scroll_temporal_clear()
		RenderingServer.global_shader_parameter_set("w3d_side_cut", Vector4.ZERO)
	for enemy in side_scroll_enemies:
		if is_instance_valid(enemy):
			enemies.erase(enemy)
			enemy.queue_free()
	side_scroll_enemies.clear()
	side_scroll_drops.clear()
	side_scroll_ufo = null
	side_scroll_bubble = null
	side_scroll_temporal_center = Vector2.ZERO
	side_scroll_temporal_shots.clear()
	side_scroll_laser_target = Vector2.ZERO
	side_scroll_laser_charge = 0.0
	side_scroll_laser_t = 0.0
	side_scroll_laser_cd = 0.0
	side_scroll_laser_damage_cd = 0.0
	side_scroll_weapon_family = ""
	side_scroll_weapon_t = 0.0
	side_scroll_weapon_cd = 0.0
	side_scroll_ufo_hits = 0
	side_scroll_ufo_damage = 0
	side_scroll_ufo_escape_t = 0.0
	side_scroll_defeat_pending = false
	for saved in side_scroll_suspended_nodes:
		var node = saved.get("node")
		if node == null or not is_instance_valid(node):
			continue
		node.set_process(bool(saved["process"]))
		node.set_physics_process(bool(saved["physics"]))
		if node is Enemy:
			node.awake = bool(saved["awake"])
	side_scroll_suspended_nodes.clear()


func _mission_test_launch_selected() -> void:
	if mission_test_entries.is_empty():
		return
	mission_test_snapshot = _mission_test_capture()
	mission_test_active = true
	var index := clampi(mission_test_sel, 0, mission_test_entries.size() - 1)
	mission_test_pending = mission_test_entries[index].duplicate(true)
	mission_test_entry = mission_test_pending.duplicate(true)
	state = "play"
	if area == "world":
		_mission_test_begin_pending()
	else:
		change_area("world")


func spawn_quest_item(qid: String, force := false) -> void:
	var d: Dictionary = quest_defs[qid]
	if quest_items.has(qid) and is_instance_valid(quest_items[qid]):
		return
	var tc: Vector2i = d["tcell"]
	if not force and not gen_chunks.get(Vector2i(tc.x / CH, tc.y / CH), false):
		return
	var sp := free_spot(tc, Vector2i(1, 1))
	if sp.x < 0:
		return
	var pr := add_prop("qitem", sp)
	if pr != null:
		pr.item = {"qid": qid}
		Game.make_light(pr, Vector2(0, -6), Color(1.0, 0.85, 0.4), 1.0, 0.8)
		quest_items[qid] = pr


func quest_event(typ: String, kind: String, champ: bool) -> void:
	var q: Dictionary = qp()
	for qid in q:
		if q[qid]["st"] != "active" or not quest_defs.has(qid):
			continue
		var d: Dictionary = quest_defs[qid]
		var hit := false
		if typ == "kill" and d["type"] == "kill" and d["kind"] == kind:
			hit = true
		elif typ == "hunt" and d["type"] == "hunt" and d["kind"] == kind:
			hit = true
		elif typ == "kill" and d["type"] == "champ" and champ:
			hit = true
		if hit and int(q[qid]["p"]) < int(d["n"]):
			q[qid]["p"] = int(q[qid]["p"]) + 1
			if quest_complete(qid):
				quest_say("MISSIONE COMPLETATA: TORNA DA %s" % d["giver"])
				snd("level")
			else:
				popup(player.position + Vector2(0, -26), "%d/%d" % [int(q[qid]["p"]), int(d["n"])], Color(0.7, 1.0, 0.85))


## nemici ancora vivi di un luogo (solo quelli che compaiono davvero al livello attuale)
func poi_left(po: Dictionary) -> int:
	var left := 0
	for en in po.get("spawns", []):
		if en.get("alive", true) and spawn_present(en):
			left += 1
	return left


func quest_update() -> void:
	var q: Dictionary = qp()
	for qid in q:
		if q[qid]["st"] != "active" or not quest_defs.has(qid) or int(q[qid]["p"]) >= 1:
			continue
		var d: Dictionary = quest_defs[qid]
		if d["type"] == "visit" and area == "world":
			for a in arenas:
				if a["def"]["id"] == d["target"] and (a["pos"] as Vector2).distance_to(player.position) < 110.0:
					q[qid]["p"] = 1
					quest_say("MISSIONE COMPLETATA: TORNA DA %s" % d["giver"])
					snd("level")
		elif d["type"] == "poi_find":
			if persist["opened"].has("poi:%d" % int(d["poi_id"])):
				q[qid]["p"] = 1
				quest_say("MISSIONE COMPLETATA: TORNA DA %s" % d["giver"])
				snd("level")
		elif d["type"] == "poi_clear" and area == "world":
			var po2: Dictionary = pois[int(d["poi_id"])]
			if po2.get("built", false):
				var left := 0
				for en in po2["spawns"]:
					if en.get("alive", true) and spawn_present(en):
						left += 1
				if left == 0:
					q[qid]["p"] = 1
					quest_say("LUOGO LIBERATO! TORNA DA %s" % d["giver"])
					snd("level")
		elif d["type"] == "clear" and area == d["dest"] and enemies.is_empty() and state == "play":
			q[qid]["p"] = 1
			quest_say("EDIFICIO LIBERATO! TORNA DA %s" % d["giver"])
			snd("level")


func quest_accept(qid: String) -> void:
	var d: Dictionary = quest_defs.get(qid, {})
	if d.is_empty():
		return
	qp()[qid] = {"st": "active", "p": 0}
	if d["type"] == "fetch" or d["type"] == "poi_fetch":
		spawn_quest_item(qid)
	save_game()
	snd("page")
	say("MISSIONE ACCETTATA: %s" % d["txt"])


func quest_claim(qid: String) -> void:
	var d: Dictionary = quest_defs.get(qid, {})
	if d.is_empty():
		return
	qp()[qid]["st"] = "done"
	player.add_souls(int(d["rs"]))
	popup(player.position + Vector2(0, -22), "+%d ISTANTI" % int(d["rs"]), Color(0.6, 1.0, 0.85))
	for i in int(d["rr"]):
		drop_relic(player.position + Vector2(randf_range(-8, 8), 14))
	if int(d["rw"]) > 0:
		drop_loot(player.position + Vector2(10, 14), Rpg.make_weapon(int(d["rw"])))
	snd("level")
	burst(player.position, Color(1.0, 0.85, 0.4), 24, 60.0, 0.6)
	save_game()


var dlg := {}


func open_dialog(v) -> void:
	var rd: Dictionary = Villager.ROLES[v.role]
	var head := "%s  (%s)" % [v.nm, rd["t"]]
	var qs: String = quest_state(v.qid)
	if qs == "new" and Story.urgent(self):
		qs = "busy"      # durante un combattimento della storia nessuno propone incarichi
	var text := ""
	var opts: Array = ["CHIUDI"]
	if day_light() < 0.4 and not v.echo:
		text = Villager.NIGHT_LINES[randi() % Villager.NIGHT_LINES.size()]
		qs = "night"
	else:
		match qs:
			"new":
				var d: Dictionary = quest_defs[v.qid]
				text = "MI SERVE UN AIUTO, STRANIERO.  %s.  CI PENSI TU?  (RICOMPENSA: %d ISTANTI%s%s)" % [d["txt"], int(d["rs"]), " + RELIQUIA" if int(d["rr"]) > 0 else "", " + ARMA RARA" if int(d["rw"]) > 0 else ""]
				opts = ["ACCETTO", "NON ORA"]
			"active":
				text = "ANCORA NIENTE? %s" % quest_progress_text(v.qid)
			"ready":
				text = "ECCOLO! SAPEVO CHE CE L'AVRESTI FATTA. PRENDI LA TUA RICOMPENSA."
				opts = ["RICEVI"]
			_:
				text = v.chat_line()
	v.spr.flip_h = player.position.x < v.position.x
	dlg = {"v": v, "head": head, "text": text, "opts": opts, "sel": 0, "qs": qs, "qid": v.qid}
	snd("page")
	state = "dialog"


func dialog_confirm() -> void:
	var qs: String = dlg["qs"]
	var sel: int = dlg["sel"]
	if qs == MinutoOttavia.QS:
		if not MinutoOttavia.presto():
			MinutoOttavia.scelto(self, sel == 1)
		return
	if qs == "new" and sel == 0:
		quest_accept(dlg["qid"])
	elif qs == "ready":
		quest_claim(dlg["qid"])
	elif qs == "enigma42":
		if not Guida.answer(self, sel):
			return          # risposta sbagliata: il computer risponde e si puo' riprovare
	dialog_close()


func dialog_close() -> void:
	if str(dlg.get("qs", "")) == MinutoOttavia.QS:      # chiudere non e' scegliere: si risponde
		return
	dlg = {}
	state = "play"


func day_light() -> float:
	var x := 0.5 - 0.5 * cos(TAU * day_t)
	return smoothstep(0.12, 0.88, x)


func day_name() -> String:
	var h := day_t * 24.0
	if h >= 5.0 and h < 8.0:
		return "ALBA"
	if h >= 8.0 and h < 17.0:
		return "GIORNO"
	if h >= 17.0 and h < 20.0:
		return "TRAMONTO"
	return "NOTTE"


func day_clock() -> String:
	var h := day_t * 24.0
	return "%02d:%02d" % [int(h), int((h - floor(h)) * 60.0)]


func make_px_tex(w: int, h: int, col: Color) -> ImageTexture:
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	im.fill(col)
	return ImageTexture.create_from_image(im)


func setup_weather() -> void:
	var wl := CanvasLayer.new()
	wl.layer = 1
	add_child(wl)
	rain_fx = CPUParticles2D.new()
	rain_fx.texture = make_px_tex(1, 6, Color(0.75, 0.85, 1.0, 0.65))
	rain_fx.amount = 150
	rain_fx.lifetime = 0.8
	rain_fx.preprocess = 0.8
	rain_fx.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain_fx.emission_rect_extents = Vector2(270, 2)
	rain_fx.position = Vector2(240, -8)
	rain_fx.direction = Vector2(0.12, 1.0)
	rain_fx.spread = 2.0
	rain_fx.gravity = Vector2.ZERO
	rain_fx.initial_velocity_min = 310.0
	rain_fx.initial_velocity_max = 350.0
	rain_fx.emitting = false
	wl.add_child(rain_fx)
	snow_fx = CPUParticles2D.new()
	snow_fx.texture = make_px_tex(2, 2, Color(1, 1, 1, 0.85))
	snow_fx.amount = 110
	snow_fx.lifetime = 8.5
	snow_fx.preprocess = 8.5
	snow_fx.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	snow_fx.emission_rect_extents = Vector2(270, 2)
	snow_fx.position = Vector2(240, -8)
	snow_fx.direction = Vector2(0.15, 1.0)
	snow_fx.spread = 28.0
	snow_fx.gravity = Vector2.ZERO
	snow_fx.initial_velocity_min = 20.0
	snow_fx.initial_velocity_max = 36.0
	snow_fx.emitting = false
	wl.add_child(snow_fx)


func set_weather(w: String) -> void:
	weather = w
	if rain_fx != null:
		rain_fx.emitting = w == "rain"
		snow_fx.emitting = w == "snow"


func update_weather(real: float) -> void:
	if rain_fx == null:
		return
	if area != "world" or player == null:
		if weather != "":
			set_weather("")
		return
	weather_t -= real
	var rain_p := [0.08, 0.22, 0.2, 0.35, 0.15, 0.0, 0.06]
	var wrong_place: bool = not weather_forced and ((weather == "snow" and cur_bio != 5) or (cur_bio == 5 and weather in ["rain", "storm"]))
	if weather_t <= 0.0 or wrong_place:
		weather_forced = false
		weather_t = randf_range(70.0, 150.0)
		var nw := ""
		var r := randf()
		var fog_p := [0.07, 0.2, 0.14, 0.2, 0.08, 0.1, 0.05]
		if cur_bio == 5:
			nw = "snow" if r < 0.7 else ("fog" if r < 0.8 else "")
		elif cur_bio >= 0 and cur_bio < rain_p.size():
			if r < rain_p[cur_bio]:
				nw = "storm" if randf() < 0.28 else "rain"
			elif r < rain_p[cur_bio] + fog_p[cur_bio]:
				nw = "fog"
		if nw != weather:
			set_weather(nw)


func add_mat(id: String, n: int) -> void:
	player.mats[id] = int(player.mats.get(id, 0)) + n
	popup(player.position + Vector2(randf_range(-6, 6), -26), "+%d %s" % [n, MAT_NAMES[id]], Color(0.8, 1.0, 0.75))
	snd("page")


func gather(p) -> void:
	var id := str(p.kind).substr(4)
	var n := randi_range(1, 2) if (id == "erba" or id == "legna") else 1
	add_mat(id, n)
	persist["broken"][key(p.cell)] = true
	props.erase(p)
	block.erase(p.cell)
	burst(p.position, Color(0.7, 1.0, 0.6), 8, 30.0, 0.35)
	p.queue_free()


func res_chunk(key: Vector2i) -> void:
	var r0 := chunk_cells(key)
	var cfg := {
		0: [["erba", 1.4], ["legna", 0.8], ["fungo", 0.3]],
		1: [["erba", 1.0], ["fungo", 1.2], ["legna", 0.4]],
		2: [["erba", 2.0], ["fungo", 1.4], ["legna", 2.2]],
		3: [["fungo", 2.4], ["erba", 1.2], ["legna", 0.6]],
		4: [["minerale", 1.2], ["erba", 0.8], ["legna", 0.4]],
		5: [["minerale", 2.0], ["erba", 0.3]],
		6: [["minerale", 2.4], ["legna", 0.8]],
	}
	var bi: int = biome[idx(Vector2i((r0.position.x + r0.end.x) / 2, (r0.position.y + r0.end.y) / 2))]
	for entry in cfg[bi]:
		var dens := float(entry[1]) * 0.45      # le risorse sono preziose: poche e da cercare
		var cnt := int(dens) + (1 if randf() < fmod(dens, 1.0) else 0)
		for k in cnt:
			var c := Vector2i(randi_range(r0.position.x + 3, r0.end.x - 4), randi_range(r0.position.y + 3, r0.end.y - 4))
			if not inb(c) or reach[idx(c)] != 1 or road[idx(c)] == 1 or cobble[idx(c)] == 1 or block.has(c) or outside[idx(c)] == 1:
				continue
			add_prop("res_" + str(entry[0]), c)


func mat_drops(kind: String, champ: bool) -> void:
	var drops := {}
	match kind:
		"deer":
			drops = {"carne": 2, "pelle": 1}
		"rabbit":
			drops = {"carne": 1}
			if randf() < 0.4:
				drops["pelle"] = 1
		"fox":
			drops = {"pelle": 1, "carne": 1}
		"bird":
			if randf() < 0.4:
				drops = {"osso": 1}
		"skeleton", "skel_archer", "ghoul", "zombie", "wraith":
			if randf() < 0.28:
				drops = {"osso": 1}
		"goblin", "goblin_archer", "goblin_shaman", "kobold", "lizardman":
			if randf() < 0.35:
				drops = {"pelle": 1}
			if randf() < 0.2:
				drops["osso"] = 1
		"orc", "troll", "ogre":
			drops = {"carne": 1 + randi() % 2}
			if randf() < 0.5:
				drops["pelle"] = 1
			if randf() < 0.4:
				drops["osso"] = 1
		"harpy":
			if randf() < 0.4:
				drops = {"osso": 1}
		"wolf":
			if randf() < 0.55:
				drops = {"pelle": 1}
			if randf() < 0.45:
				drops["carne"] = 1
		"spider", "bat", "ooze":
			if randf() < 0.18:
				drops = {"fungo": 1}
	if champ:
		drops["osso"] = int(drops.get("osso", 0)) + 2
		drops["minerale"] = int(drops.get("minerale", 0)) + 1
	if not kind in ["deer", "rabbit", "fox", "bird"] and not champ and randf() < 0.5:      # dai mostri comuni si ricava la meta'
		return
	for k in drops:
		if not champ and randf() > 0.6:
			continue      # non ogni bestia lascia materiali
		add_mat(k, int(drops[k]))


func can_craft(rc: Dictionary) -> bool:
	for k in rc["cost"]:
		if int(player.mats.get(k, 0)) < craft_cost(rc, k):
			return false
	return true


## CONSUMABILI: si creano al campo, restano in borsa e si usano a piacere (Z cambia oggetto, X usa)
const ITEM_ORDER := ["infuso", "arrosto", "forza", "pelle", "fuoco"]


## oggetti usabili con Z/X: quelli nella cintura
func item_ids() -> Array:
	var out: Array = []
	for id in player.belt:
		if int(player.items.get(id, 0)) > 0:
			out.append(id)
	if not run_mode:
		for s in player.spirits:
			if float(s.get("t", 0.0)) <= 0.0:
				out.append("anima:" + str(s["k"]))
	return out


## evoca un'anima di scorta: dura poco e poi e' persa
func summon_spirit(kind: String) -> void:
	if player.spirits.any(func(s): return float(s.get("t", 0.0)) > 0.0):
		say("UNO SPIRITO E' GIA' AL TUO FIANCO")
		return
	for s in player.spirits:
		if s["k"] == kind:
			s["t"] = Spirit.DURATA
	sync_spirits()
	player.item_sel = 0
	snd("level")
	burst(player.position, Color(0.5, 0.95, 1.0), 24, 60.0, 0.6)
	popup(player.position + Vector2(0, -22), str(Spirit.DATA[kind]["n"]), Color(0.7, 0.95, 1.0))


## un oggetto nuovo va nella cintura se c'e' posto
func belt_auto(id: String) -> void:
	if not player.belt.has(id) and player.belt.size() < player.BELT_MAX:
		player.belt.append(id)


func relic_gain(rid: String, n: int) -> void:
	player.relics[rid] = player.relic_own(rid) + n
	if not player.relic_eq.has(rid) and player.relic_eq.size() < player.RELIC_MAX:
		player.relic_eq.append(rid)


func item_name(id: String) -> String:
	if id.begins_with("anima:"):
		return "SPIRITO: " + str(Spirit.DATA[id.substr(6)]["n"])
	if player.brews.has(id):
		return str(player.brews[id]["n"])
	for rc in RECIPES:
		if rc["id"] == id:
			return str(rc["n"])
	return id


func item_current() -> String:
	var ids := item_ids()
	if ids.is_empty():
		return ""
	return str(ids[clampi(player.item_sel, 0, ids.size() - 1)])


## il nome del comando di un'azione per chi sta giocando adesso: pad o tastiera
func cmd(action: String) -> String:
	return Keybinds.pad_text(action) if use_pad else Keybinds.key_text(action)


func item_cycle() -> void:
	var ids := item_ids()
	if ids.is_empty():
		say("NON HAI OGGETTI: CREALI AL CAMPO")
		return
	player.item_sel = (clampi(player.item_sel, 0, ids.size() - 1) + 1) % ids.size()
	snd("page")
	say(item_name(str(ids[player.item_sel])))


func item_use() -> void:
	var id := item_current()
	if id == "":
		say("NON HAI OGGETTI: CREALI AL CAMPO")
		return
	if id.begins_with("anima:"):
		summon_spirit(id.substr(6))
		return
	if player.brews.has(id) and not use_brew(player.brews[id]["fx"]):
		return
	match id:
		"infuso":
			if player.flasks >= player.max_flasks:
				say("LE FIALE SONO GIA' PIENE")
				return
			player.flasks += 1
		"arrosto":
			if player.hp >= player.max_hp - 1.0:
				say("SEI GIA' IN SALUTE")
				return
			player.hp = minf(player.max_hp, player.hp + player.max_hp * 0.45)
		"forza", "pelle", "fuoco":
			if player.buffs.has(id) and float(player.buffs[id]) > 60.0:
				say("EFFETTO GIA' ATTIVO")
				return
			player.buffs[id] = 240.0
	if id.begins_with("b:chrono:"):
		Consigli.fatto(self, "usa")
	player.items[id] = int(player.items[id]) - 1
	if int(player.items[id]) <= 0:
		player.items.erase(id)
		player.belt.erase(id)
	player.item_sel = clampi(player.item_sel, 0, maxi(0, item_ids().size() - 1))
	snd("drink")
	burst(player.position, Color(1.0, 0.85, 0.5), 12, 35.0, 0.5)
	popup(player.position + Vector2(0, -22), item_name(id), Color(0.8, 1.0, 0.8))


## effetto di una pozione creata alla forgia; false se non servirebbe a nulla
func use_brew(fx: Dictionary) -> bool:
	var base := str(fx["base"])
	var v := float(fx["v"])
	var bf: Dictionary = fx.get("buffs", {})
	match base:
		"chrono":
			Chrono._use(self, str(fx["cid"]))
		"heal":
			if player.hp >= player.max_hp - 1.0 and bf.is_empty():
				say("SEI GIA' IN SALUTE")
				return false
			player.hp = minf(player.max_hp, player.hp + player.max_hp * v)
		"mana":
			if player.mana >= player.max_mana - 1.0 and bf.is_empty():
				say("IL MANA E' GIA' PIENO")
				return false
			player.mana = minf(player.max_mana, player.mana + player.max_mana * v)
		"flask":
			if player.flasks >= player.max_flasks and bf.is_empty():
				say("LE FIALE SONO GIA' PIENE")
				return false
			player.flasks = mini(player.max_flasks, player.flasks + int(v))
	for k in bf:
		var cur := float(player.bval.get(k, 0.0)) if player.buffs.has(k) else 0.0
		player.buffs[k] = maxf(float(player.buffs.get(k, 0.0)), float(fx["dur"]))
		player.bval[k] = maxf(cur, float(bf[k]))
	return true


# ------------------------------------------------------------------ forgia (artigianato componibile)
var craft_tab := 0
var craft_row := 0
var craft_vals: Array = [[0, 0, 0, 0, 0], [0, 0], [1, 0, 0, 0], [0, 0, 0, 1], [0]]      # indici: si parte dalla qualita' 1, l'unica permessa ai primi livelli


func craft_ids() -> Array:
	var sl := Forge.slots(craft_tab)
	var out: Array = []
	for i in sl.size():
		var opts: Array = sl[i][1]
		var vi: int = clampi(int(craft_vals[craft_tab][i]), 0, opts.size() - 1)
		out.append(opts[vi][0])
	return out


## apre la forgia gia' sulla prima cosa che si puo' creare coi materiali che si hanno
func craft_open() -> void:
	craft_sel = 0
	craft_row = 0
	state = "craft"
	snd("page")
	var pronte := Consigli.ricette(self)
	for tipo in ["arma", "armatura", "crono"]:
		if not pronte.has(tipo):
			continue
		craft_tab = int(pronte[tipo][0])
		var sl := Forge.slots(craft_tab)
		var scelte: Array = pronte[tipo][1]
		for i in sl.size():
			var opts: Array = sl[i][1]
			for k in opts.size():
				if str(opts[k][0]) == str(scelte[i]):
					craft_vals[craft_tab][i] = k
		craft_row = sl.size() + 1      # il cursore e' su CREA
		return


func craft_preview() -> Dictionary:
	return Forge.make(craft_tab, craft_ids(), player)


func craft_afford(cost: Dictionary) -> bool:
	for k in cost:
		if int(player.mats.get(k, 0)) < int(cost[k]):
			return false
	return true


## cambia scheda o scelta nella forgia (riga 0 = schede, ultima = CREA)
func craft_step(dx: int) -> void:
	if craft_row == 0:
		craft_tab = (craft_tab + dx + Forge.TABS.size()) % Forge.TABS.size()
		snd("page")
		return
	var sl := Forge.slots(craft_tab)
	var i := craft_row - 1
	if i >= sl.size():
		return
	var n: int = (sl[i][1] as Array).size()
	craft_vals[craft_tab][i] = (int(craft_vals[craft_tab][i]) + dx + n) % n
	snd("page")


func craft_make() -> void:
	var res := Forge.make(craft_tab, craft_ids(), player, true)
	if str(res.get("err", "")) != "":
		say(str(res["err"]))
		return
	PlayLog.note(self, "forgia", "scheda %d %s" % [craft_tab, str(craft_ids())])
	var tipo_forgia: String = {0: "forgia_arma", 2: "forgia_armatura", 4: "forgia_crono"}.get(craft_tab, "forgia")
	var cost: Dictionary = res["cost"]
	if not craft_afford(cost):
		say("MATERIALI INSUFFICIENTI")
		snd("hurt")
		return
	var it: Dictionary = res["item"]
	match craft_tab:
		0:
			if player.wslots[1] == null:
				player.wslots[1] = it
				player.wcur = 1
				say("FORGIATA E IMPUGNATA: %s" % str(it["nm"]).to_upper())
			elif player.bag_free() > 0:
				player.bag.append({"k": "w", "w": it})
				say("FORGIATA, IN BORSA: %s   (I PER EQUIPAGGIARE)" % str(it["nm"]).to_upper())
			else:
				say("BORSA PIENA: LIBERA SPAZIO CON I")
				return
		1:
			var rc: Dictionary = (it.get("rc", {}) as Dictionary).duplicate()
			for k in cost:
				rc[k] = int(rc.get(k, 0)) + int(cost[k])
			it["rc"] = rc
			player.wslots[player.wcur] = it
			say("MODIFICATA: %s" % Rpg.wname(it).to_upper())
		2:
			var sl := str(it["slot"])
			if not player.armor.has(sl):
				player.armor[sl] = it
				say("INDOSSI: %s" % str(it["n"]))
			elif player.bag_free() > 0:
				player.bag.append({"k": "a", "a": it})
				say("IN BORSA: %s   (I PER INDOSSARE)" % str(it["n"]))
			else:
				say("BORSA PIENA: LIBERA SPAZIO CON I")
				return
		4:
			var jid := str(it["junk"])
			var given := false
			match str(it["t"]):
				"w":
					given = _give_weapon(it)
				"a":
					given = _give_armor(it)
				"v":
					given = SealOne.give_visor(self)
				_:
					given = _give_brew(it)
			if not given:
				return
			Chrono.owned[jid] = int(Chrono.owned.get(jid, 0)) - 1
			if int(Chrono.owned[jid]) <= 0:
				Chrono.owned.erase(jid)
		_:
			if not _give_brew(it):
				return
	for k in cost:
		player.mats[k] = int(player.mats[k]) - int(cost[k])
		if int(player.mats[k]) <= 0:
			player.mats.erase(k)
	player.apply_stats()
	Consigli.fatto(self, tipo_forgia)
	snd("buy")
	burst(player.position, Color(1.0, 0.85, 0.5), 14, 40.0, 0.5)
	save_game()


## consegna al giocatore gli oggetti ottenuti dagli anacronismi (false se la borsa e' piena)
func _give_weapon(w: Dictionary, how := "TRASFORMATO") -> bool:
	w.erase("t")
	w.erase("junk")
	if player.wslots[1] == null:
		player.wslots[1] = w
		player.wcur = 1
		say("%s E IMPUGNATO: %s" % [how, str(w["nm"]).to_upper()])
	elif player.bag_free() > 0:
		player.bag.append({"k": "w", "w": w})
		say("%s, IN BORSA: %s   (I PER EQUIPAGGIARE)" % [how, str(w["nm"]).to_upper()])
	else:
		say("BORSA PIENA: LIBERA SPAZIO CON I")
		return false
	return true


func _give_armor(a: Dictionary) -> bool:
	a.erase("t")
	a.erase("junk")
	var sl := str(a["slot"])
	if not player.armor.has(sl):
		player.armor[sl] = a
		say("INDOSSI: %s" % str(a["n"]))
	elif player.bag_free() > 0:
		player.bag.append({"k": "a", "a": a})
		say("IN BORSA: %s   (I PER INDOSSARE)" % str(a["n"]))
	else:
		say("BORSA PIENA: LIBERA SPAZIO CON I")
		return false
	return true


func _give_brew(it: Dictionary) -> bool:
	var id := str(it["id"])
	if int(player.items.get(id, 0)) >= 9:
		say("SCORTA PIENA (MAX 9)")
		return false
	if int(player.items.get(id, 0)) == 0 and player.bag_free() <= 0:
		say("BORSA PIENA: LIBERA SPAZIO CON I")
		return false
	player.brews[id] = {"n": it["n"], "fx": it["fx"]}
	player.items[id] = int(player.items.get(id, 0)) + 1
	belt_auto(id)
	say("%s IN BORSA%s" % [str(it["n"]), ": %s CAMBIA, %s USA" % [cmd("item_next"), cmd("item_use")] if player.belt.has(id) else " (CINTURA PIENA: AGGIUNGILA CON I)"])
	return true


## oggetto utile evocato: va in borsa come consumabile (stesso sistema delle pozioni); false se non c'e' posto
func stock_chrono(cid: String, nm: String) -> bool:
	var id := "b:chrono:%s" % cid
	if int(player.items.get(id, 0)) >= 9:
		return false
	if int(player.items.get(id, 0)) == 0 and player.bag_free() <= 0:
		return false
	player.brews[id] = {"n": nm, "fx": {"base": "chrono", "cid": cid, "v": 0.0, "dur": 0.0, "buffs": {}}}
	player.items[id] = int(player.items.get(id, 0)) + 1
	belt_auto(id)
	say("%s IN BORSA%s" % [nm, ": %s CAMBIA, %s USA" % [cmd("item_next"), cmd("item_use")] if player.belt.has(id) else " (CINTURA PIENA: AGGIUNGILA CON I)"])
	return true


## bolla spazio-temporale: un tasto, un oggetto a caso dal passato o dal futuro
func can_throw_chrono_bubble() -> bool:
	return is_instance_valid(active_chrono_bubble) and active_chrono_bubble.can_throw()


func summon() -> void:
	if state != "play" or player == null:
		return
	if is_instance_valid(active_chrono_bubble):
		active_chrono_bubble.try_throw()
		return
	if Story.sing_wait(self):
		Story.power_up(self)       # il primo tasto dopo il recupero dell'apparecchio: POWER UP!
		return
	if not Story.has_chrono(self):
		say("NON HAI NESSUN APPARECCHIO PER EVOCARE")
		return
	if player.chrono < Chrono.COST:
		say("CRONOTONE: %d%%" % int(player.chrono))
		snd("hurt")
		return
	player.chrono -= Chrono.COST
	if has_meta("esattore"):      # anche le evocazioni vanno sul conto (esattore.gd)
		get_meta("esattore").segna(2.0)
	var r := Chrono.roll(player.lv, player.pity)
	r = Echoes.maybe(self, r)
	r = SealOne.forced_roll(self, r)      # la tappa del visore: arriva la maschera da sub       # ogni tanto, al posto dell'oggetto, torna indietro un personaggio (echoes.gd)
	PlayLog.note(self, "evocazione", "%s %s" % [r["cls"], r["id"]])
	NightDebt.ricorda(r)
	Consigli.fatto(self, "evoca")
	player.pity = player.pity + 1 if str(r["cls"]) == "junk" else 0
	TemporalLocks.on_summon(self)
	active_chrono_bubble = ChronoBubble.spawn(self, r, str(r["cls"]) != "junk" and str(r["cls"]) != "use")
	var key := Keybinds.pad_text("summon") if use_pad else Keybinds.key_text("summon")
	if Consigli.volte(self, "lancia") < 3:      # chi ha imparato a scagliare non ha piu' bisogno di leggerlo
		say(Loc.t("PREMI %s DURANTE LA BOLLA PER LANCIARE" % key))


## ricarica del Cronotone in combattimento: da sola un'evocazione ogni 33 secondi, con le uccisioni circa ogni 20-30
const RICARICA_AL_SECONDO := 3.0
const RAGGIO_COMBATTIMENTO := 220.0


func ricarica_chrono(dt: float) -> void:
	if state != "play" or player == null or player.chrono >= Chrono.MAX_E or is_instance_valid(active_chrono_bubble) or not Story.has_chrono(self):
		return
	for e in enemies:
		if is_instance_valid(e) and e.awake and not e.dying and e.position.distance_squared_to(player.position) < RAGGIO_COMBATTIMENTO * RAGGIO_COMBATTIMENTO:
			chrono_gain(RICARICA_AL_SECONDO * dt)
			return


## ricarica del Cronotone uccidendo
func chrono_gain(n: float) -> void:
	player.chrono = minf(Chrono.MAX_E, player.chrono + n * Anomalie.chrono_mult())


# ------------------------------------------------------------------ borsa ed equipaggiamento (il mondo non si ferma)
const INV_TABS := ["TUTTO", "ARMI", "ARMAT.", "POZIONI", "MATER.", "RELIQ.", "DIARIO"]      # l'ultima apre journal.gd
const ITEM_COL := {"infuso": "erba", "arrosto": "carne", "forza": "fungo", "pelle": "osso", "fuoco": "carne"}
var inv_open := false
var inv_tab := 0
var inv_cell := 0
var inv_side := 1          # 0 = personaggio (slot), 1 = borsa
var inv_slot := 0          # 0-1 armi, 2-4 armatura, 5-8 cintura, 9-11 reliquie
var inv_scroll := 0
var inv_confirm := ""
var inv_confirm_t := 0.0
var inv_back_t := -1.0
var inv_back_used := false


## voci mostrate nella borsa per la scheda scelta
func inv_list(tab: int) -> Array:
	var out: Array = []
	if tab in [0, 1]:
		for i in player.bag.size():
			if str(player.bag[i]["k"]) == "w":
				out.append({"k": "w", "w": player.bag[i]["w"], "bi": i})
	if tab in [0, 2]:
		for i in player.bag.size():
			if str(player.bag[i]["k"]) == "a":
				out.append({"k": "a", "a": player.bag[i]["a"], "bi": i})
	if tab in [0, 3]:
		var ids: Array = []
		for id in ITEM_ORDER:
			if int(player.items.get(id, 0)) > 0:
				ids.append(id)
		for id in player.items:
			if not ids.has(id) and int(player.items[id]) > 0:
				ids.append(id)
		for id in ids:
			out.append({"k": "b", "id": id, "n": int(player.items[id]), "eq": player.belt.has(id)})
	if tab in [0, 5]:
		for rr in Relics.LIST:
			var rid := str(rr["id"])
			if player.relic_own(rid) > 0:
				out.append({"k": "r", "id": rid, "n": player.relic_own(rid), "eq": player.relic_eq.has(rid)})
	if tab in [0, 4]:
		for mid in MAT_ORDER:
			if int(player.mats.get(mid, 0)) > 0:
				out.append({"k": "m", "id": mid, "n": int(player.mats[mid])})
	return out


## colore della fiala di una pozione (base della ricetta)
func brew_base(id: String) -> String:
	if id.begins_with("b:"):
		return id.split(":")[1]
	return str(ITEM_COL.get(id, "erba"))


## cosa c'e' nello slot n del personaggio (null se vuoto)
func inv_slot_entry(n: int):
	if n <= 1:
		return null if player.wslots[n] == null else {"k": "w", "w": player.wslots[n]}
	if n <= 4:
		var sl: String = Forge.PIECES[n - 2]
		return {"k": "a", "a": player.armor[sl]} if player.armor.has(sl) else null
	if n <= 8:
		var bi := n - 5
		if bi < player.belt.size():
			var id: String = player.belt[bi]
			return {"k": "b", "id": id, "n": int(player.items.get(id, 0)), "eq": true}
		return null
	var ri := n - 9
	if ri < player.relic_eq.size():
		var rid: String = player.relic_eq[ri]
		return {"k": "r", "id": rid, "n": player.relic_own(rid), "eq": true}
	return null


func inv_selected():
	if inv_side == 0:
		return inv_slot_entry(inv_slot)
	var lst := inv_list(inv_tab)
	return lst[inv_cell] if inv_cell < lst.size() else null


func inv_toggle() -> void:
	inv_open = not inv_open
	inv_confirm = ""
	if inv_open:
		inv_side = 1
		inv_cell = clampi(inv_cell, 0, maxi(0, inv_list(inv_tab).size() - 1))
	snd("page")


## confronto con il pezzo indossato: [nome, segno, testo]
func inv_compare(e: Dictionary) -> Array:
	var out: Array = []
	if str(e["k"]) == "w":
		var cur: Dictionary = player.weapon()
		var a := _wvals(e["w"])
		var b := _wvals(cur)
		for k in [["DANNO", "b", 100.0, "%"], ["VELOCITA'", "sp", 100.0, "%"], ["CRITICO", "cr", 100.0, "%"], ["PORTATA", "rc", 1.0, ""], ["STAMINA", "st", -100.0, "%"]]:
			var d := (float(a[k[1]]) - float(b[k[1]])) * float(k[2])
			if absf(d) >= 0.5:
				out.append([k[0], d, "%+d%s" % [int(round(d * (1.0 if float(k[2]) > 0.0 else -1.0))), k[3]]])
	elif str(e["k"]) == "a":
		var sl := str(e["a"]["slot"])
		var cur_st: Dictionary = player.armor[sl]["st"] if player.armor.has(sl) else {}
		var new_st: Dictionary = e["a"]["st"]
		for k in Forge.ASTAT_N:
			var d := float(new_st.get(k, 0.0)) - float(cur_st.get(k, 0.0))
			var pct: bool = k in Forge.PCT
			if absf(d) < (0.004 if pct else 0.05):
				continue
			var good := d if k != "mv" or true else d
			out.append([Forge.ASTAT_N[k], good, ("%+.1f%%" % (d * 100.0)) if pct else ("%+.2f/s" % d if k == "rg" else "%+d" % int(round(d)))])
		if cur_st.is_empty():
			out.push_front(["SLOT VUOTO", 1.0, ""])
	return out


func _wvals(w: Dictionary) -> Dictionary:
	var m: Dictionary = w.get("mods", {})
	return {"b": float(w["b"]), "sp": float(m.get("sp", 0.0)), "cr": float(m.get("cr", 0.0)) + 0.08 * (w["a"] as Array).count("acuta"),
		"rc": float(m.get("rc", 0.0)), "st": float(m.get("st", 0.0))}


## materiali restituiti smontando: meta' del costo di creazione (o in base alla rarita' per gli oggetti trovati)
func salvage_of(e: Dictionary) -> Dictionary:
	var src: Dictionary = {}
	if str(e["k"]) == "w":
		src = e["w"].get("rc", {})
		if src.is_empty():
			var r := int(e["w"]["r"])
			return {"minerale": 1 + r, "legna": 1, "osso": r} if r > 0 else {"minerale": 1, "legna": 1}
	elif str(e["k"]) == "a":
		src = e["a"].get("rc", {"pelle": 2})
	var out := {}
	for k in src:
		var n := int(src[k]) / 2
		if n > 0:
			out[k] = n
	return out


func inv_action(kind: String) -> void:
	var e = inv_selected()
	if e == null:
		return
	var k := str(e["k"])
	match kind:
		"equip":
			if inv_side == 0:
				_inv_unequip(e)
			else:
				_inv_equip(e)
				Consigli.fatto(self, "indossa")
		"smonta":
			if inv_side == 0 or not (k in ["w", "a"]):
				say("SI SMONTANO SOLO ARMI E ARMATURE IN BORSA")
				return
			var sv := salvage_of(e)
			player.bag.remove_at(int(e["bi"]))
			var parts: Array = []
			for mk in sv:
				player.mats[mk] = int(player.mats.get(mk, 0)) + int(sv[mk])
				parts.append("%d %s" % [int(sv[mk]), MAT_NAMES[mk]])
			say("SMONTATO: " + (", ".join(parts) if not parts.is_empty() else "NULLA DI UTILE"))
			snd("buy")
		"getta":
			var tag := "%s:%s:%d" % [k, str(e.get("id", "")), int(e.get("bi", -1))]
			if inv_confirm != tag or inv_confirm_t <= 0.0:
				inv_confirm = tag
				inv_confirm_t = 2.5
				say("PREMI DI NUOVO PER GETTARE")
				return
			inv_confirm = ""
			if inv_side == 0:
				say("TOGLILO PRIMA DI GETTARLO")
				return
			match k:
				"w":
					player.bag.remove_at(int(e["bi"]))
					drop_loot(player.position + Vector2(0, 12), e["w"])
				"a":
					player.bag.remove_at(int(e["bi"]))
					drop_loot(player.position + Vector2(0, 12), {"k": "a", "a": e["a"]})
				"r":
					var rid := str(e["id"])
					player.relics[rid] = player.relic_own(rid) - 1
					if player.relic_own(rid) <= 0:
						player.relics.erase(rid)
						player.relic_eq.erase(rid)
					drop_loot(player.position + Vector2(0, 12), {"k": "relic", "id": rid})
				"b":
					var id := str(e["id"])
					player.items[id] = int(player.items[id]) - 1
					if int(player.items[id]) <= 0:
						player.items.erase(id)
						player.belt.erase(id)
				"m":
					player.mats.erase(str(e["id"]))
			say("GETTATO")
			snd("page")
	player.apply_stats()
	player.hp = minf(player.hp, player.max_hp)
	inv_cell = clampi(inv_cell, 0, maxi(0, inv_list(inv_tab).size() - 1))


func _inv_equip(e: Dictionary) -> void:
	match str(e["k"]):
		"w":
			var bi := int(e["bi"])
			if player.wslots[1] == null:
				player.wslots[1] = e["w"]
				player.bag.remove_at(bi)
				player.wcur = 1
			else:
				var old: Dictionary = player.wslots[player.wcur]
				player.wslots[player.wcur] = e["w"]
				player.bag[bi] = {"k": "w", "w": old}
			say("IMPUGNI: %s" % Rpg.wname(player.weapon()).to_upper())
		"a":
			var bi := int(e["bi"])
			var sl := str(e["a"]["slot"])
			if player.armor.has(sl):
				player.bag[bi] = {"k": "a", "a": player.armor[sl]}
			else:
				player.bag.remove_at(bi)
			player.armor[sl] = e["a"]
			say("INDOSSI: %s" % str(e["a"]["n"]))
		"b":
			var id := str(e["id"])
			if player.belt.has(id):
				player.belt.erase(id)
				say("TOLTA DALLA CINTURA")
			elif player.belt.size() >= player.BELT_MAX:
				say("CINTURA PIENA (4): TOGLINE UNA")
				return
			else:
				player.belt.append(id)
				say("NELLA CINTURA: %s CAMBIA, %s USA" % [cmd("item_next"), cmd("item_use")])
		"r":
			var rid := str(e["id"])
			if player.relic_eq.has(rid):
				player.relic_eq.erase(rid)
				say("RELIQUIA TOLTA: %s" % Relics.info(rid)["n"])
			elif player.relic_eq.size() >= player.RELIC_MAX:
				say("PUOI INDOSSARE SOLO 3 RELIQUIE: TOGLINE UNA")
				return
			else:
				player.relic_eq.append(rid)
				say("RELIQUIA INDOSSATA: %s" % Relics.info(rid)["n"])
		"m":
			say("MATERIALE PER LA FORGIA (AL FALO', C)")
			return
	snd("page")


func _inv_unequip(e: Dictionary) -> void:
	var n := inv_slot
	if n <= 1:
		if player.wslots[1 - n] == null:
			say("TI SERVE ALMENO UN'ARMA")
			return
		if player.bag_free() <= 0:
			say("BORSA PIENA")
			return
		player.bag.append({"k": "w", "w": player.wslots[n]})
		player.wslots[n] = null
		if n == 0:
			player.wslots[0] = player.wslots[1]
			player.wslots[1] = null
		player.wcur = 0
		say("ARMA RIPOSTA IN BORSA")
	elif n <= 4:
		if player.bag_free() <= 0:
			say("BORSA PIENA")
			return
		var sl: String = Forge.PIECES[n - 2]
		player.bag.append({"k": "a", "a": player.armor[sl]})
		player.armor.erase(sl)
		say("ARMATURA RIPOSTA IN BORSA")
	elif n <= 8:
		player.belt.erase(str(e["id"]))
		say("TOLTA DALLA CINTURA")
	else:
		player.relic_eq.erase(str(e["id"]))
		say("RELIQUIA TOLTA")
	snd("page")


func inv_move(dx: int, dy: int) -> void:
	if inv_side == 0:
		if dx > 0:
			inv_side = 1
			return
		if dy != 0:
			inv_slot = (inv_slot + dy + 12) % 12
		elif dx < 0:
			inv_slot = (inv_slot + 11) % 12
		return
	var n := inv_list(inv_tab).size()
	var col := inv_cell % 12
	if dx < 0 and col == 0:
		inv_side = 0
		return
	var nc := inv_cell + dx + dy * 12
	if n > 0:
		inv_cell = clampi(nc, 0, n - 1) if (dy == 0 or (nc >= 0 and nc < n)) else inv_cell
	var row := inv_cell / 12
	if row < inv_scroll:
		inv_scroll = row
	elif row > inv_scroll + 2:
		inv_scroll = row - 2


func inv_input(ev: InputEvent) -> bool:
	var key: bool = ev is InputEventKey and ev.pressed
	var pad: bool = ev is InputEventJoypadButton and ev.pressed
	if (key and not ev.echo and (ev.keycode == KEY_I or ev.keycode == KEY_ESCAPE)) or (pad and ev.button_index == JOY_BUTTON_B):
		inv_toggle()
		return true
	if ev.is_action_pressed("ui_left", true) or (key and ev.keycode in [KEY_A]) or (pad and ev.button_index == JOY_BUTTON_DPAD_LEFT):
		inv_move(-1, 0)
	elif ev.is_action_pressed("ui_right", true) or (key and ev.keycode in [KEY_D]) or (pad and ev.button_index == JOY_BUTTON_DPAD_RIGHT):
		inv_move(1, 0)
	elif ev.is_action_pressed("ui_up", true) or (key and ev.keycode in [KEY_W]) or (pad and ev.button_index == JOY_BUTTON_DPAD_UP):
		inv_move(0, -1)
	elif ev.is_action_pressed("ui_down", true) or (key and ev.keycode in [KEY_S]) or (pad and ev.button_index == JOY_BUTTON_DPAD_DOWN):
		inv_move(0, 1)
	elif (key and not ev.echo and ev.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]) or (pad and ev.button_index == JOY_BUTTON_A):
		inv_action("equip")
	elif (key and not ev.echo and ev.keycode == KEY_X) or (pad and ev.button_index == JOY_BUTTON_X):
		inv_action("smonta")
	elif (key and not ev.echo and ev.keycode == KEY_G) or (pad and ev.button_index == JOY_BUTTON_Y):
		inv_action("getta")
	elif key and not ev.echo and ev.keycode == KEY_TAB:
		inv_side = 1 - inv_side
	elif (key and not ev.echo and ev.keycode == KEY_Q) or (pad and ev.button_index == JOY_BUTTON_LEFT_SHOULDER):
		inv_tab = (inv_tab + INV_TABS.size() - 1) % INV_TABS.size()
		if inv_tab == INV_TABS.size() - 1:
			inv_tab -= 1
		inv_cell = 0
		inv_scroll = 0
		inv_side = 1
	elif (key and not ev.echo and ev.keycode == KEY_E) or (pad and ev.button_index == JOY_BUTTON_RIGHT_SHOULDER):
		inv_tab = (inv_tab + 1) % INV_TABS.size()
		if inv_tab == INV_TABS.size() - 1:
			inv_tab = 0
			Journal.apri(self, 0)
		inv_cell = 0
		inv_scroll = 0
		inv_side = 1
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var hit: Array = hud.inv_hit(ev.position - hud.position)
		if hit.is_empty():
			return true
		match str(hit[0]):
			"tab":
				if int(hit[1]) == INV_TABS.size() - 1:
					Journal.apri(self, 0)
					return true
				inv_tab = int(hit[1])
				inv_cell = 0
				inv_scroll = 0
				inv_side = 1
			"slot":
				if inv_side == 0 and inv_slot == int(hit[1]):
					inv_action("equip")
				inv_side = 0
				inv_slot = int(hit[1])
			"cell":
				var ci := int(hit[1]) + inv_scroll * 12
				if ci < inv_list(inv_tab).size():
					if inv_side == 1 and inv_cell == ci:
						inv_action("equip")
					inv_side = 1
					inv_cell = ci
	else:
		return (ev is InputEventKey) or (ev is InputEventJoypadButton)   # gli altri tasti non arrivano al personaggio
	return true


## Back del pad: tocco = cambia oggetto, tenuto = apre/chiude la borsa
func inv_pad_update(real: float) -> void:
	if inv_confirm_t > 0.0:
		inv_confirm_t -= real
	if inv_back_t < 0.0:
		return
	inv_back_t += real
	if inv_back_t >= 0.45 and not inv_back_used:
		inv_back_used = true
		inv_toggle()


func craft_cost(rc: Dictionary, mat: String) -> int:
	var n: int = int(rc["cost"][mat])
	if rc["id"] == "affila" and mat == "minerale":
		n += int(player.weapon().get("u", 0))
	return n


func craft_do(i: int) -> void:
	var rc: Dictionary = RECIPES[i]
	if str(rc["id"]) == "reliquia" and player.lv < 8:
		say("L'AMULETO D'OSSA RICHIEDE IL LIVELLO 8")
		return
	if not can_craft(rc):
		say("MATERIALI INSUFFICIENTI")
		return
	match str(rc["id"]):
		"infuso", "arrosto", "forza", "pelle", "fuoco":
			if int(player.items.get(str(rc["id"]), 0)) >= 9:
				say("SCORTA PIENA (MAX 9)")
				return
			player.items[str(rc["id"])] = int(player.items.get(str(rc["id"]), 0)) + 1
			if item_ids().size() == 1:
				player.item_sel = 0
		"affila":
			var w: Dictionary = player.weapon()
			if int(w.get("u", 0)) >= 5:
				say("L'ARMA E' GIA' AL MASSIMO")
				return
			w["b"] = float(w["b"]) + 0.06
			w["u"] = int(w.get("u", 0)) + 1
		"reliquia":
			var rid := Relics.roll()
			relic_gain(rid, 1)
			player.apply_stats()
			say("RELIQUIA: %s" % Relics.info(rid)["n"])
	for k in rc["cost"]:
		player.mats[k] = int(player.mats[k]) - craft_cost(rc, k)
		if int(player.mats[k]) <= 0:
			player.mats.erase(k)
	snd("buy")
	burst(player.position, Color(1.0, 0.85, 0.5), 14, 40.0, 0.5)
	if str(rc["id"]) in ITEM_ORDER:
		say("%s IN BORSA: %s CAMBIA OGGETTO, %s USA" % [rc["n"], cmd("item_next"), cmd("item_use")])
	elif str(rc["id"]) != "reliquia":
		say("REALIZZATO: %s" % rc["n"])
	save_game()


var craft_sel := 0


func critter_died(c) -> void:
	critters.erase(c)
	mat_drops(str(c.kind), false)
	quest_event("hunt", c.kind, false)
	snd("hit")
	burst(c.position, Color(0.75, 0.15, 0.3), 10, 50.0, 0.4)
	drop(c.position, "soul", int(c.d["souls"]))
	c.queue_free()


func place_fauna() -> void:
	# animali e abitanti dipendono dalla regione: la vita del mondo
	var cfg := {
		0: [["rat", 8, Color.WHITE], ["bird", 6, Color.WHITE], ["rabbit", 4, Color.WHITE]],
		1: [["bird", 10, Color.WHITE], ["rat", 6, Color.WHITE]],
		2: [["deer", 14, Color.WHITE], ["rabbit", 12, Color.WHITE], ["bird", 8, Color.WHITE], ["fox", 3, Color(1, 0.7, 0.4)]],
		3: [["frog", 18, Color(0.9, 1.0, 0.8)], ["bird", 4, Color.WHITE]],
		4: [["bird", 8, Color.WHITE], ["rat", 4, Color.WHITE]],
		5: [["fox", 8, Color(1.6, 1.7, 1.9)], ["rabbit", 5, Color(1.5, 1.6, 1.8)]],
		6: [["rat", 12, Color.WHITE], ["bird", 6, Color.WHITE]],
	}
	for si in cfg:
		for entry in cfg[si]:
			var placed := 0
			var tries := 0
			while placed < int(entry[1]) and tries < 300:
				tries += 1
				var c: Vector2i = SEEDS[si] + Vector2i(randi_range(-34, 34), randi_range(-28, 28))
				if not inb(c) or biome[idx(c)] != si or not is_floor(c) or block.has(c) or outside[idx(c)] == 1 or water[idx(c)] == 1 or reach[idx(c)] != 1:
					continue
				var cr := Critter.new()
				cr.setup(self, str(entry[0]), cell_pos(c) + Vector2(randf_range(-6, 6), randf_range(-6, 6)), entry[2])
				ents.add_child(cr)
				critters.append(cr)
				placed += 1


func place_villagers() -> void:
	var qgiven := {}
	# i caduti non tornano (village_mind.gd): per questo gli abitanti sono piu' numerosi di un tempo
	var sets := [[0, 18, 22], [2, 5, 9], [3, 6, 10], [5, 4, 8]]
	var rosters := {
		0: ["contadino", "contadina", "anziano", "fabbro", "guardia", "guardia", "bambino", "monaco", "cacciatore",
			"guardia", "contadino", "contadina", "bambino", "cacciatore", "contadina", "guardia", "contadino", "fabbro"],
		2: ["cacciatore", "cacciatore", "contadina", "cacciatore", "contadino"],
		3: ["contadino", "anziano", "contadina", "contadino", "cacciatore", "contadina"],
		5: ["cacciatore", "anziano", "contadina", "contadino"],
	}
	for se in sets:
		var si: int = se[0]
		var center: Vector2i = SEEDS[si]
		var door := cell_pos(center)
		var best := 1e9
		for dd in doors:
			var dp: Vector2 = dd["pos"]
			var dist := dp.distance_to(cell_pos(center))
			if dist < best and dist < 28.0 * Game.TS:
				best = dist
				door = dp + Vector2(0, 12)
		var pts: Array = []
		for k in 200:
			if pts.size() >= 8:
				break
			var c := center + Vector2i(randi_range(-int(se[2]), int(se[2])), randi_range(-int(se[2]), int(se[2])))
			if not inb(c) or not is_floor(c) or block.has(c) or reserved.has(c):
				continue
			if si == 0 and cobble[idx(c)] != 1:
				continue
			pts.append(cell_pos(c))
		if pts.is_empty():
			continue
		for i in int(se[1]):
			var vid := "%d_%d" % [si, i]
			if VillageMind.is_dead(self, vid):
				continue      # e' caduto in una battaglia: non torna
			var v := Villager.new()
			v.vid = vid
			var sp: Vector2 = pts[randi() % pts.size()]
			var vdoor := door
			var best2 := 1e9
			for dd in doors:
				var dp2: Vector2 = dd["pos"]
				var d2 := dp2.distance_to(sp)
				if d2 < best2 and d2 < 30.0 * Game.TS and randf() < 0.5:
					best2 = d2
					vdoor = dp2 + Vector2(0, 12)
			var ros: Array = rosters[si]
			var role_id: String = str(ros[i % ros.size()])
			v.setup(self, role_id, sp, vdoor, pts, si)
			if QT.has(role_id) and not qgiven.has("%d_%s" % [si, role_id]):
				qgiven["%d_%s" % [si, role_id]] = true
				var qid := "%d_%s_%d" % [si, role_id, i]
				var qd: Dictionary = (QT[role_id] as Dictionary).duplicate()
				qd["giver"] = v.nm
				qd["center"] = center
				if qd["type"] == "fetch":
					for k in 300:
						var tc := center + Vector2i(randi_range(-60, 60), randi_range(-50, 50))
						if inb(tc) and is_floor(tc) and not block.has(tc) and reach[idx(tc)] == 1 and road[idx(tc)] == 0 and not in_settlement(tc) and outside[idx(tc)] == 0:
							qd["tcell"] = tc
							break
					if not qd.has("tcell"):
						qd = {}
				elif qd["type"] == "clear":
					var cands: Array = []
					for dd in doors:
						var pr: PackedStringArray = str(dd["dest"]).split("|")
						var dc := Vector2i(int(pr[2]), int(pr[3]))
						if not (pr[1] == "house" and in_settlement(dc)) and Vector2(dc).distance_to(Vector2(center)) < 95.0:
							cands.append(dd)
					if cands.is_empty():
						qd = {}
					else:
						var pick: Dictionary = cands[randi() % cands.size()]
						qd["dest"] = pick["dest"]
						qd["tpos"] = pick["pos"]
				elif qd["type"] == "visit":
					qd["target"] = "a_cim"
				elif str(qd["type"]).begins_with("poi_"):
					var allowed: Array = qd["poi"]
					var cands2: Array = pois.filter(func(x): return allowed.has(x["type"]))
					cands2.sort_custom(func(a, b): return Vector2(a["cell"]).distance_squared_to(Vector2(center)) < Vector2(b["cell"]).distance_squared_to(Vector2(center)))
					if cands2.is_empty():
						qd = {}
					else:
						var chosen: Dictionary = cands2[randi() % mini(3, cands2.size())]
						qd["poi_id"] = int(chosen["id"])
						qd["txt"] = str(qd["txt"]) % str(chosen["n"])
						qd["tcell"] = (chosen["cell"] as Vector2i) + Vector2i(3, 3)
						qd["tpos"] = cell_pos(chosen["cell"])
				if not qd.is_empty():
					quest_defs[qid] = qd
					v.qid = qid
			ents.add_child(v)
			villagers.append(v)
	PaeseVivo.azzera(self)


func place_arenas() -> void:
	arenas.clear()
	for ad in ARENAS:
		var c: Vector2i = ad["cella"] if ad.has("cella") else SEEDS[int(ad["si"])] + ad["off"]
		if not inb(c) or water[idx(c)] == 1:
			continue
		var rr: int = int(ad["r"]) + 3
		clear_disc(c, rr)
		for dy in range(-rr, rr + 1):
			for dx in range(-rr, rr + 1):
				var cc := c + Vector2i(dx, dy)
				if inb(cc) and grid[idx(cc)] == 1:
					reach[idx(cc)] = 1
					cobble[idx(cc)] = 1 if dx * dx + dy * dy <= int(ad["r"] * ad["r"]) - 6 and ad["id"] != "a_bosco" else cobble[idx(cc)]
		var done: bool = persist["opened"].has("arena:" + str(ad["id"]))
		var cp := cell_pos(c)
		var ring: Array = ad["ring"]
		for i in int(ad["rn"]):
			var ang := TAU * i / float(ad["rn"]) + 0.3
			var rc := c + Vector2i(roundi(cos(ang) * ad["r"]), roundi(sin(ang) * ad["r"]))
			var nm: String = ring[i % ring.size()]
			if ad["mode"] == "bell" and (Vector2(rc - c) - CampanaCine.CENTRO).length() < 6.0:
				continue      # li' c'e' la torre
			if nm == "brazier":
				add_prop("brazier", rc)
			elif nm.begins_with("top_dead"):
				place_tree(nm, rc)
			else:
				try_place(nm, rc, nm == "crystal_top_ice")
		if ad["mode"] == "bell":
			var bp := add_prop("bell", c)
			if bp != null:
				cp = bp.position
				if done:
					bp.spr.modulate = Color(0.55, 0.55, 0.6)
		else:
			var core := add_prop("arena_core", c)
			if core != null:
				core.spr.offset = Vector2(0, -2)
				if done:
					core.spr.modulate = Color(0.5, 0.5, 0.55)
				else:
					Game.make_light(core, Vector2(0, -4), Color(1.0, 0.35, 0.25), 1.6, 0.7)
		arenas.append({"def": ad, "center": c, "pos": cp, "done": done, "active": false, "wave": 0, "t": 0.0, "alive": []})


func arena_start(a: Dictionary) -> void:
	a["active"] = true
	a["wave"] = 0
	a["t"] = 1.8
	a["alive"] = []
	say("%s: LA SFIDA HA INIZIO" % a["def"]["n"])
	snd("roar")
	shake(4.0)


func arena_wave(a: Dictionary) -> void:
	var d: Dictionary = a["def"]
	var waves: Array = d["waves"]
	var w: Array = waves[int(a["wave"])]
	var tier: int = Game.BIO[int(d["si"])]["tier"]
	var n_tot := 0
	for ent in w:
		n_tot += int(ent[1])
	var k := 0
	for ent in w:
		for j in int(ent[1]):
			var ang := TAU * k / float(maxi(1, n_tot)) + randf() * 0.4
			var pos: Vector2 = a["pos"] + Vector2.from_angle(ang) * (float(d["r"]) * Game.TS * 0.85)
			var mult := 1.0 + tier * 0.14 + int(a["wave"]) * 0.08
			var kind: String = ent[0]
			var e := spawn_enemy(kind, pos, mult, false, Color.WHITE)
			e.awake = true
			e.set_process(true)
			(a["alive"] as Array).append(e)
			burst(pos, Color(0.8, 0.2, 0.2), 8, 40.0, 0.4)
			k += 1
	a["wave"] = int(a["wave"]) + 1
	say("%s  -  ONDATA %d / %d" % [d["n"], a["wave"], waves.size()])
	snd("hit")
	if str(d["id"]) == "a_fond":
		for hz in 3:
			var hp: Vector2 = a["pos"] + Vector2.from_angle(randf() * TAU) * randf_range(30.0, 70.0)
			spawn_hazard(hp, 20.0, 1.2, 4.0, 10.0, 0.5, Color(1.0, 0.45, 0.1))


func arena_finish(a: Dictionary) -> void:
	var d: Dictionary = a["def"]
	a["done"] = true
	a["active"] = false
	persist["opened"]["arena:" + str(d["id"])] = true
	var pos: Vector2 = a["pos"]
	for i in int(d["rel"]):
		drop_relic(pos + Vector2(randf_range(-10, 10), 14))
	if int(d["wpn"]) > 0:
		drop_loot(pos + Vector2(randf_range(-14, 14), 18), Rpg.make_weapon(int(d["wpn"])))
	for i in 6:
		drop(pos + Vector2(randf_range(-10, 10), 10), "soul", int(d["souls"]) / 6)
	burst(pos, Color(1.0, 0.8, 0.35), 40, 80.0, 0.8)
	snd("level")
	say("%s: SFIDA SUPERATA" % d["n"])
	save_game()


func arena_update(real: float) -> void:
	if side_scroll_active:
		return
	for a in arenas:
		if a["done"]:
			continue
		if not a["active"]:
			if a["def"]["mode"] == "enter" and (a["pos"] as Vector2).distance_to(player.position) < 46.0:
				arena_start(a)
			continue
		var live: Array = []
		for e in a["alive"]:
			if is_instance_valid(e) and enemies.has(e):
				live.append(e)
		a["alive"] = live
		if live.is_empty():
			a["t"] = float(a["t"]) - real
			if float(a["t"]) <= 0.0:
				if int(a["wave"]) >= (a["def"]["waves"] as Array).size():
					arena_finish(a)
				else:
					arena_wave(a)
					a["t"] = 2.2


func arena_cancel() -> void:
	for a in arenas:
		if a["active"]:
			for e in a["alive"]:
				if is_instance_valid(e):
					enemies.erase(e)
					e.queue_free()
			a["alive"] = []
			a["active"] = false


func place_shrines() -> void:
	for si in range(1, SEEDS.size()):
		var tier: int = Game.BIO[si]["tier"]
		for n in 2:
			var c0: Vector2i = SEEDS[si] + Vector2i(randi_range(-24, 24), randi_range(-20, 20))
			if not inb(c0) or outside[idx(c0)] == 1 or water[idx(c0)] == 1:
				continue
			clear_disc(c0, 2)
			var sp := free_spot(c0, Vector2i(1, 1))
			if sp.x < 0:
				continue
			var sh := add_prop("shrine", sp)
			if sh != null:
				sh.item = {"cost": 150 + 130 * tier}
				reach[idx(sp)] = 1
				Game.make_light(sh, Vector2(0, -6), Color(0.5, 0.7, 1.0), 1.0, 0.7)


func place_gates() -> void:
	for gd in GATE_DEF:
		var gid: String = gd["id"]
		if not gate_cell.has(gid) or persist["opened"].has("gate:" + gid):
			continue
		var g: Vector2i = gate_cell[gid]
		var cells: Array = []
		for dy in range(-4, 5):
			var cc := Vector2i(g.x, g.y + dy)
			if inb(cc) and bridge[idx(cc)] == 1:
				cells.append(cc)
				block[cc] = true
		var pr := Prop.new()
		pr.setup_top("gate_top", g + Vector2i(0, -1), Vector2i(1, 3))
		pr.dest = gid
		pr.item = {"cells": cells}
		ents.add_child(pr)
		props.append(pr)
		Game.make_light(pr, Vector2(8, -24), Color(1.0, 0.7, 0.35), 1.2, 0.6)


func gate_try(p: Prop) -> void:
	var gd: Dictionary = {}
	for d in GATE_DEF:
		if d["id"] == p.dest:
			gd = d
	var req: String = gd.get("req", "")
	if req != "" and not persist["bosses"].has(req):
		say(str(gd["msg"]))
		return
	var side: String = gd.get("side", "")
	var gx: float = (p.cell.x + 0.5) * Game.TS
	if side == "E" and player.position.x < gx:
		if not Campaign.grapple_gate(self, p, gx):
			say(str(gd["msg"]))
		return
	if side == "W" and player.position.x > gx:
		say(str(gd["msg"]))
		return
	for cc in p.item["cells"]:
		block.erase(cc)
	persist["opened"]["gate:" + p.dest] = true
	props.erase(p)
	snd("slam")
	say("IL CANCELLO SI APRE")
	p.queue_free()
	save_game()


## Godot disegna al massimo ~16 luci per oggetto: con decine di torce nel villaggio le altre sparivano
## e comparivano blocchi neri. Teniamo accese solo le piu' vicine al giocatore.
const LIGHT_BUDGET := 10


func cull_lights() -> void:
	var cand: Array = []
	var lim := 340.0 / maxf(0.3, player.cam.zoom.x)
	for f in flick:
		# il controllo viene prima: assegnare a una variabile tipizzata un oggetto gia' rimosso e' un errore
		if not is_instance_valid(f[0]):
			continue
		var l: PointLight2D = f[0]
		var d2: float = l.global_position.distance_squared_to(player.position)
		cand.append([d2, l])
	cand.sort_custom(func(a, b): return a[0] < b[0])
	for i in cand.size():
		(cand[i][1] as PointLight2D).enabled = i < LIGHT_BUDGET and float(cand[i][0]) < lim * lim


func add_gate(dest: String, c: Vector2i, col: Color) -> void:
	var p := add_prop("portal", c)
	if p == null:
		return
	p.dest = dest
	returns[dest] = c
	Game.make_light(p, Vector2(0, -8), col, 4.5, 0.9)
	Game.make_fire(p, Vector2(0, -14), false)


# ------------------------------------------------------------------ arredo del mondo (vista dall'alto)
func tex_fp(name: String) -> Vector2i:
	if name == "ritual_top":
		return RITO_FP
	if name == "belltower_top":
		return TORRE_FP
	var t: Texture2D = Game.tex(name)
	return Vector2i(maxi(1, ceili((t.get_width() - 4) / 16.0)), maxi(1, ceili((t.get_height() - 4) / 16.0)))


func area_free(c: Vector2i, f: Vector2i) -> bool:
	for dy in f.y:
		for dx in f.x:
			var cc := Vector2i(c.x + dx, c.y + dy)
			if not is_floor(cc) or block.has(cc) or reserved.has(cc):
				return false
	return true


## segnaposto restituito da try_place nel mondo aperto (i chiamanti controllano solo che non sia null)
var dummy_prop: Prop = null


func try_place(name: String, c: Vector2i, fx := false) -> Prop:
	if name.begins_with("roof_") and name.count("_") == 2:
		name += "_%d" % int(Game.hh(c.x, c.y) * 3.0)
	var f := tex_fp(name)
	if name == "cart_top":
		for tcell in tent_cells:
			if absi((tcell as Vector2i).x - c.x) < 7 and absi((tcell as Vector2i).y - c.y) < 7:
				return null   # niente carri accanto alle tende
	if not area_free(c, f):
		return null
	if area == "world" and (PaesePalude.copre(c) or PaesePalude.copre(c + f - Vector2i.ONE) or PiazzalePedaggio.copre(c) or PiazzalePedaggio.copre(c + f - Vector2i.ONE)):
		return null
	if area == "world" and (RoadNetwork.blocks_path(self, c, f) or W3DLandmarks.would_block_road(self, name, c, f)):
		return null
	if area == "world" and persist["broken"].has(key(c)):
		return null   # distrutto dal giocatore
	if area == "world" and name != "belltower_top" and Rect2i(torre_rect().position + Vector2i(1, TORRE_FP.y), Vector2i(7, 8)).intersects(Rect2i(c, f)):
		return null   # niente massi o arredi davanti alla porta del campanile alto
	if name.begins_with("tent"):
		tent_cells.append(c)
	if area == "world":
		# il mondo aperto e' solo 3D: l'oggetto decorativo non ha piu' un nodo 2D (migliaia di nodi inutili), resta solo l'ingombro nella logica
		for dy in f.y:
			for dx in f.x:
				block[Vector2i(c.x + dx, c.y + dy)] = true
		W3DLandmarks.record(self, name, c, f)
		if dummy_prop == null:
			dummy_prop = Prop.new()
		return dummy_prop
	var p := Prop.new()
	p.setup_top(name, c, f)
	p.set_meta("via", "try_place")
	p.set_meta("fx", fx)
	if area == "world" and inb(c):
		p.spr.modulate *= Game.tone(biome[idx(c)])
	var cells: Array = []
	for dy in f.y:
		for dx in f.x:
			block[Vector2i(c.x + dx, c.y + dy)] = true
			cells.append(Vector2i(c.x + dx, c.y + dy))
	ents.add_child(p)
	register_dest(p, name, cells, key(c))
	if area.begins_with("int|"):
		furn.append([p, cells])
	add_fx(p, name, f, fx)
	register_door(name, c, f)
	return p


func register_door(name: String, c: Vector2i, f: Vector2i, quiet := false) -> void:
	if area != "world":
		return
	var ty := ""
	if name.begins_with("roof_"):
		ty = "house"
	elif name.begins_with("chapel_top"):
		ty = "chapel"
	elif name.begins_with("mausoleum_top"):
		ty = "mausoleum"
	elif name.begins_with("tower_top"):
		ty = "tower"
	elif name.begins_with("smithy_top"):
		ty = "smithy"
	elif name.begins_with("archive_top"):
		ty = "archive"
	elif name.begins_with("sanatorium_top"):
		ty = "sanatorium"
	if ty == "":
		return
	if ty == "house" and not quiet:
		randf()  # mantiene invariata la sequenza casuale (compatibilita' coi salvataggi)
	# ingresso invisibile al centro del lato anteriore: basta avvicinarsi
	var pos := Vector2(c.x * Game.TS + f.x * 8, (c.y + f.y) * Game.TS)
	doors.append({"pos": pos, "hw": float(f.x * 8 - 3), "dest": "int|%s|%d|%d" % [ty, c.x, c.y], "cell": Vector2i(floori(pos.x / Game.TS), c.y + f.y)})


## albero/cespuglio visto dall'alto: la chioma e' grande ma solo il tronco (cella centrale) blocca
# alberi a dimensione doppia: disattivati (gli sprite generati dall'AI avevano contorni brutti); da rifare a codice
const BIG_TREES := true
var tent_cells: Array = []


func big_tree_ok(c: Vector2i) -> bool:
	# la chioma grande occupa ~3 celle per lato: serve spazio libero attorno (niente oggetti/recinti/muri)
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var cc := c + Vector2i(dx, dy)
			if block.has(cc) or reserved.has(cc):
				return false
			if absi(dx) <= 2 and absi(dy) <= 2 and not is_floor(cc):
				return false
	return true


func place_tree(name: String, center_c: Vector2i) -> void:
	if BIG_TREES and (name.begins_with("top_dead_") or name.begins_with("top_sick_")) and is_floor(center_c) and big_tree_ok(center_c):
		name = "tbig_" + name.substr(4)
		name = name.substr(0, name.length() - 1) + str(int(Game.hh(center_c.x, center_c.y) * 10.0) % 10)
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				reserved[center_c + Vector2i(dx, dy)] = true
	var f := tex_fp(name)
	var c := center_c - f / 2
	if not is_floor(center_c) or block.has(center_c) or (area == "world" and (PaesePalude.copre(center_c) or PiazzalePedaggio.copre(center_c))):
		return
	if area == "world" and (road_keep.has(center_c) or W3DLandmarks.would_block_road(self, "tree", center_c, Vector2i.ONE)):
		return
	if area == "world" and persist["broken"].has(key(center_c)):
		return   # abbattuto dal giocatore
	if area == "world":
		block[center_c] = true       # solo 3D: nessun nodo 2D per gli alberi, resta l'ingombro
		W3DLandmarks.record(self, "tree", center_c, Vector2i.ONE)
		return
	var p := Prop.new()
	p.setup_top(name, c, f, true)
	block[center_c] = true
	ents.add_child(p)
	register_dest(p, name, [center_c], key(center_c))


func add_fx(p: Prop, name: String, f: Vector2i, fx: bool) -> void:
	if not fx:
		return
	var g := Scenery.glow(name)
	var sz := Vector2(f.x, f.y) * Game.TS * 0.5
	if not g.is_empty():
		var l := Game.make_light(p, Vector2(sz.x, -sz.y), g[0], g[1], g[2])
		flick.append([l, g[2], randf() * 10.0])
	if name.begins_with("roof_") or name.begins_with("smithy") or name.begins_with("chapel"):
		var sm := Game.make_fire(p, Vector2(randf_range(sz.x * 0.4, sz.x * 1.6), -sz.y * randf_range(0.6, 1.4)), false)
		sm.color_ramp = null
		sm.color = Color(0.4, 0.38, 0.45, 0.3)
		sm.gravity = Vector2(3, -8)
		sm.lifetime = 2.4
		sm.amount = 4
		sm.scale_amount_max = 3.0


# ---------------- composizioni pianificate
func roof_name(w: int, h: int, theme: String) -> String:
	var pools := {
		"village": ["slate", "slate", "rust", "rust", "wood", "thatch", "moss"],
		"swamp": ["thatch", "moss", "wood"], "ice": ["ice", "ice", "slate"],
		"forge": ["ash", "ash", "rust"], "cem": ["slate", "ash"],
	}
	var pl: Array = pools[theme]
	return "roof_%dx%d_%s" % [w, h, pl[randi() % pl.size()]]


const SIZES := [[3, 3], [4, 3], [5, 3], [4, 4], [3, 4], [4, 2], [3, 2], [2, 3], [2, 2]]


func fence_line(a: Vector2i, b: Vector2i, gap_from: int, gap_to: int, iron: bool) -> void:
	# recinto lungo una linea orizzontale o verticale, con un varco (indici lungo la linea)
	var horiz := a.y == b.y
	var n := (b.x - a.x) if horiz else (b.y - a.y)
	var nm := "fence_%s_%s" % ["h" if horiz else "v", "iron" if iron else "wood"]
	for k in range(0, n + 1):
		if k >= gap_from and k <= gap_to:
			continue
		var c := Vector2i(a.x + k, a.y) if horiz else Vector2i(a.x, a.y + k)
		try_place(nm, c)


func fenced_rect(o: Vector2i, w: int, h: int, gate_side: int, iron: bool) -> void:
	# gate_side: 0 = sud, 1 = nord
	var gx := w / 2 - 1
	var gy := 0 if gate_side == 1 else h - 1
	fence_line(o, o + Vector2i(w - 1, 0), gx if gate_side == 1 else -1, gx + 2 if gate_side == 1 else -2, iron)
	fence_line(o + Vector2i(0, h - 1), o + Vector2i(w - 1, h - 1), gx if gate_side == 0 else -1, gx + 2 if gate_side == 0 else -2, iron)
	fence_line(o + Vector2i(0, 1), o + Vector2i(0, h - 2), -1, -2, iron)
	fence_line(o + Vector2i(w - 1, 1), o + Vector2i(w - 1, h - 2), -1, -2, iron)


## il terreno che un edificio del cimitero occupa davvero in 3D: la cappella, col campanile, sporge verso nord
func tomb_ground(name: String, c: Vector2i) -> Rect2i:
	var f := tex_fp(name)
	var out := Rect2i(c, f)
	if name.begins_with("chapel_top"):
		out = out.merge(Rect2i(c.x + f.x / 2 - 3, c.y + f.y - 10, 7, 10))
	return out


## dove mettere una cappella o un mausoleo senza che stia su una strada. Il cimitero di Vespra sta su un crocevia: al
## posto previsto la carreggiata gli passerebbe dentro. Si sceglie il posto libero piu' vicino, meglio dentro il
## recinto; dove non passa nessuna strada resta quello previsto.
func off_road_spot(name: String, wanted: Vector2i, yard: Rect2i, taken: Array) -> Vector2i:
	var lanes := {}
	for path: Array in road_paths.values() + trails:
		for cell: Vector2i in path:
			if yard.grow(16).has_point(cell):
				lanes[cell] = true
	var clear := func(c: Vector2i) -> bool:
		var ground := tomb_ground(name, c)
		if taken.any(func(other: Rect2i): return other.grow(1).intersects(ground)):
			return false
		var wide := ground.grow(2)
		for cell: Vector2i in lanes:
			if wide.has_point(cell):
				return false
		return true
	if clear.call(wanted):
		return wanted
	var best := wanted
	var score := INF
	for dy in range(-16, 17):
		for dx in range(-16, 17):
			var c := wanted + Vector2i(dx, dy)
			var cost := Vector2(dx, dy).length() + (0.0 if yard.encloses(tomb_ground(name, c)) else 20.0)
			if cost < score and area_free(c, tex_fp(name)) and clear.call(c):
				best = c
				score = cost
	return best


func graveyard(o: Vector2i, w: int, h: int, chapel_roof: String, mausoleums: int) -> void:
	fenced_rect(o, w, h, 0, true)
	var top := 1
	var yard := Rect2i(o, Vector2i(w, h))
	var taken: Array = []
	if chapel_roof != "":
		var spot := off_road_spot(chapel_roof, o + Vector2i(w / 2 - 2, 1), yard, taken)
		taken.append(tomb_ground(chapel_roof, spot))
		try_place(chapel_roof, spot, true)
		top = 9
	for k in mausoleums:
		var spot := off_road_spot("mausoleum_top", o + Vector2i(2 + k * (w - 7), 1), yard, taken)
		taken.append(tomb_ground("mausoleum_top", spot))
		try_place("mausoleum_top", spot, false)
	var kinds := ["grave_mound_0", "grave_mound_1", "grave_slab_0", "grave_slab_1", "grave_cross_0", "grave_cross_1", "grave_mound_0", "grave_cross_0"]
	for gy in range(o.y + top + 1, o.y + h - 3, 3):
		for gx in range(o.x + 2, o.x + w - 2, 2):
			if randf() < 0.28:
				continue
			try_place(kinds[randi() % kinds.size()], Vector2i(gx, gy))
	place_tree("top_dead_%d" % (randi() % 4), o + Vector2i(1, h - 2))
	place_tree("top_dead_%d" % (randi() % 4), o + Vector2i(w - 2, h - 2))
	try_place("lamp_top", o + Vector2i(w / 2 - 2, h), true)
	try_place("lamp_top", o + Vector2i(w / 2 + 2, h), true)


## il cimitero grande e' fitto e disordinato: altre tombe fra i vialetti, ossa e alberi secchi. Usa un generatore
## proprio, cosi' il resto del mondo non cambia; il vialetto centrale (dal cancello alla cappella) resta libero.
func crowd_graveyard(o: Vector2i, w: int, h: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed * 41 + 7
	for att in 260:
		var cell := o + Vector2i(rng.randi_range(1, w - 2), rng.randi_range(1, h - 4))
		var aisle := absi(cell.x - (o.x + w / 2)) <= 2
		var crowded := false
		for dy in range(-1, 3):
			for dx in range(-1, 2):
				if block.has(cell + Vector2i(dx, dy)):      # una cella libera tutt'intorno: in 3D le lapidi sono piu' larghe
					crowded = true
		var front_lane := cell.y >= o.y + 4 and cell.y <= o.y + 6      # davanti alle porte dei mausolei si passa
		if aisle or crowded or front_lane:
			continue
		var roll := rng.randf()
		if roll < 0.8:
			try_place(["grave_mound_0", "grave_slab_0", "grave_slab_1", "grave_cross_0", "grave_cross_1"][rng.randi() % 5], cell)
		elif roll < 0.92:
			try_place("skullpile", cell)
		else:
			place_tree("top_dead_%d" % rng.randi_range(0, 3), cell)


func build_village() -> void:
	var v := SEEDS[0]
	# strade acciottolate e piazza
	for x in range(-24, 25):
		for dy in range(-1, 2):
			cobble[idx(v + Vector2i(x, dy))] = 1
	for y in range(-19, 20):
		for dx in range(-1, 2):
			cobble[idx(v + Vector2i(dx, y))] = 1
	for dy in range(-6, 7):
		for dx in range(-6, 7):
			if dx * dx + dy * dy <= 30:
				cobble[idx(v + Vector2i(dx, dy))] = 1
	# case allineate lungo il viale (file nord e sud)
	for side in [-1, 1]:
		var x := -23
		while x < 22:
			var sz: Array = SIZES[randi() % SIZES.size()]
			var w: int = sz[0]
			var h: int = mini(sz[1], 4)
			if x + w > -7 and x < 6:
				x = 6
				continue
			var by := -2 - h if side < 0 else 3
			if x + w >= 23:
				break
			try_place(roof_name(w, h, "village"), v + Vector2i(x, by), true)
			x += w + randi_range(1, 2)
	# case lungo il viale verticale
	for side in [-1, 1]:
		for yr in [[-17, -8], [8, 17]]:
			if yr[0] < 0 and side > 0:
				continue  # il cimitero occupa l'angolo nord-est
			var y: int = yr[0]
			while y < yr[1]:
				var sz: Array = SIZES[randi() % SIZES.size()]
				var w: int = sz[0]
				var h: int = sz[1]
				var bx := -2 - w if side < 0 else 3
				if y + h > yr[1] + 4:
					break
				try_place(roof_name(w, h, "village"), v + Vector2i(bx, y), true)
				y += h + randi_range(1, 2)
	# cimitero e cappella nell'angolo nord-est
	graveyard(v + Vector2i(7, -18), 17, 10, "", 1)
	try_place("chapel_top_slate", v + Vector2i(-24, -18), true)
	# piazza: pozzo, bancarelle, lampioni
	try_place("well_top", v + Vector2i(-2, -3))
	try_place("stall_top_0", v + Vector2i(-8, -3))
	try_place("stall_top_1", v + Vector2i(5, -4))
	try_place("stall_top_2", v + Vector2i(-8, 3))
	try_place("stall_top_0", v + Vector2i(5, 4))
	for x in [-22, -18, -15, -12, -9, -7, 7, 9, 12, 15, 18, 22]:
		try_place("lamp_top", v + Vector2i(x, -2), true)
		try_place("lamp_top", v + Vector2i(x, 2), true)
	for y in [-14, -8, 8, 14]:
		try_place("lamp_top", v + Vector2i(-2, y), true)
		try_place("lamp_top", v + Vector2i(2, y), true)
	try_place("cart_top", v + Vector2i(-21, 2))
	try_place("cart_top", v + Vector2i(15, -2))
	# recinto del villaggio con quattro cancelli
	var o := v + Vector2i(-26, -20)
	fence_line(o, o + Vector2i(52, 0), 24, 28, true)
	fence_line(o + Vector2i(0, 40), o + Vector2i(52, 40), 24, 28, true)
	fence_line(o + Vector2i(0, 1), o + Vector2i(0, 39), 18, 22, true)
	fence_line(o + Vector2i(52, 1), o + Vector2i(52, 39), 18, 22, true)
	# cortili: alberi secchi, cespugli, botti, casse e fieno
	for y in range(-19, 20):
		for x in range(-25, 26):
			var c := v + Vector2i(x, y)
			if cobble[idx(c)] == 1 or block.has(c) or not is_floor(c):
				continue
			var r := randf()
			if r < 0.012:
				place_tree("top_dead_%d" % (randi() % 4) if randf() < 0.7 else "top_sick_%d" % (randi() % 4), c)
			elif r < 0.03:
				place_tree("bush_sick_%d" % (randi() % 4), c)
			elif r < 0.033:
				try_place(["barrel_top", "crate_top", "hay_top"][randi() % 3], c)


## quartiere industriale: griglia di vie acciottolate, isolati di case, fonderie e una piazza con statua
func build_district(c: Vector2i) -> void:
	var hy := [-12, 0, 11]
	var vx := [-20, -1, 18]
	for x in range(-31, 32):
		for y0 in hy:
			for dy in 3:
				var cc := c + Vector2i(x, y0 + dy)
				if inb(cc) and grid[idx(cc)] == 1:
					cobble[idx(cc)] = 1
	for y in range(-22, 23):
		for x0 in vx:
			for dx in 3:
				var cc := c + Vector2i(x0 + dx, y)
				if inb(cc) and grid[idx(cc)] == 1:
					cobble[idx(cc)] = 1
	# fonderie (edifici con interno) agli incroci principali
	try_place("smithy_top", c + Vector2i(-15, -8), true)
	try_place("smithy_top", c + Vector2i(5, 4), true)
	# isolati
	var bands_y := [[-21, -13], [-9, -1], [3, 10], [14, 21]]
	var bands_x := [[-30, -21], [-17, -2], [2, 17], [21, 30]]
	for by in bands_y:
		var bh: int = by[1] - by[0] + 1
		for bx in bands_x:
			var x: int = bx[0]
			while x < bx[1] - 1:
				var sz: Array = SIZES[randi() % SIZES.size()]
				var w: int = sz[0]
				var h: int = mini(sz[1], bh)
				if x + w > bx[1] + 1:
					w = bx[1] + 1 - x
					if w < 2:
						break
				var placed := try_place(roof_name(w, h, "forge"), c + Vector2i(x, by[0] + bh - h), true)
				x += w + (1 if placed != null else 2)
	# piazza con statua e lampioni lungo le vie
	try_place("statue_top", c + Vector2i(-4, -4))
	try_place("well_top", c + Vector2i(4, -5))
	for x in range(-28, 30, 6):
		for y0 in hy:
			try_place("lamp_top", c + Vector2i(x, y0 - 1), true)
	for y in range(-20, 21, 6):
		for x0 in vx:
			try_place("lamp_top", c + Vector2i(x0 - 1, y), true)
	for i in 4:
		try_place(["barrel_top", "crate_top", "cart_top"][randi() % 3], c + Vector2i(randi_range(-29, 29), randi_range(-21, 21)))


func build_camp(c: Vector2i, n_tents: int, with_cart: bool) -> void:
	try_place("campfire_top", c, true)
	for k in n_tents:
		var a := TAU * k / n_tents + 0.5
		try_place("tent_top_%d" % (k % 3), c + Vector2i(roundi(cos(a) * 5.0) - 1, roundi(sin(a) * 4.0) - 1))
	if with_cart:
		try_place("cart_top", c + Vector2i(-7, 5))
	for k in 3:
		try_place(["barrel_top", "crate_top", "hay_top"][k], c + Vector2i(randi_range(-3, 3), randi_range(-3, 3)))
	for k in 2:
		var bc := c + Vector2i(randi_range(-4, 4), randi_range(-4, 4))
		if area_free(bc, Vector2i(1, 1)):
			var pt := Prop.new()
			pt.setup_top(["bone_skull_0", "bone_ribs_0"][k], bc, Vector2i(1, 1))
			ents.add_child(pt)


func build_ring(c: Vector2i, name: String, radius: float, n: int, center_name: String) -> void:
	for k in n:
		var a := TAU * k / n
		try_place(name, c + Vector2i(roundi(cos(a) * radius), roundi(sin(a) * radius)), true)
	if center_name != "":
		try_place(center_name, c, true)


func build_ruin(o: Vector2i, w: int, h: int, pal: String) -> void:
	# muri perimetrali spezzati con varchi e colonne all'interno
	for x in range(0, w, 3):
		if randf() < 0.75:
			try_place("wall_top_h3", o + Vector2i(x, 0))
		if randf() < 0.75:
			try_place("wall_top_h3", o + Vector2i(x, h - 1))
	for y in range(1, h - 1, 3):
		if randf() < 0.7:
			try_place("wall_top_v3", o + Vector2i(0, y))
		if randf() < 0.7:
			try_place("wall_top_v3", o + Vector2i(w - 1, y))
	for x in range(3, w - 3, 3):
		try_place("column_top", o + Vector2i(x, 3))
		try_place("column_top", o + Vector2i(x, h - 4))
	try_place("statue_top", o + Vector2i(w / 2 - 1, h / 2 - 1), true)


func build_hamlet(c: Vector2i, n: int, theme: String) -> void:
	try_place("well_top", c + Vector2i(-1, -1))
	for k in n:
		var a := TAU * k / n + 0.3
		var sz: Array = SIZES[randi() % SIZES.size()]
		var w: int = sz[0]
		var h: int = sz[1]
		var pc := c + Vector2i(roundi(cos(a) * 8.0) - w / 2, roundi(sin(a) * 6.5) - h / 2)
		try_place(roof_name(w, h, theme), pc, true)
	for k in 3:
		place_tree("bush_sick_%d" % (randi() % 4), c + Vector2i(randi_range(-5, 5), randi_range(-4, 4)))
	try_place("lamp_top", c + Vector2i(2, 0), true)


func place_structures() -> void:
	build_village()
	graveyard(SEEDS[1] + Vector2i(-9, -7), 19, 15, "chapel_top_slate", 2)
	for graves: Vector2i in world_plan.get("cemeteries", []):
		graveyard(graves - WorldPlan.CEMETERY_SIZE / 2, WorldPlan.CEMETERY_SIZE.x, WorldPlan.CEMETERY_SIZE.y, "", 1)
	crowd_graveyard(SEEDS[1] + Vector2i(-9, -7), 19, 15)
	build_camp(SEEDS[2] + Vector2i(0, 0), 4, true)
	build_hamlet(SEEDS[3], 4, "swamp")
	build_ruin(SEEDS[4] + Vector2i(-11, -9), 23, 18, "cat")
	try_place("chapel_top_ash", SEEDS[4] + Vector2i(-2, -8), true)
	try_place("tower_top", SEEDS[4] + Vector2i(10, -5), true)
	try_place("tower_top", SEEDS[4] + Vector2i(-13, 5), true)
	build_ring(SEEDS[5] + Vector2i(2, 2), "menhir_top_ice", 6.0, 8, "crystal_top_ice")
	build_hamlet(SEEDS[5] + Vector2i(-2, -2), 3, "ice")
	build_district(SEEDS[6])
	for si in range(1, SEEDS.size()):
		add_champion(SEEDS[si] + Vector2i(randi_range(-9, 9), randi_range(7, 12)), 1.2)


func decorate_nook(c: Vector2i, b: int) -> void:
	var p: String = Scenery.PAL[b]
	match randi() % 4:
		0:
			try_place("wall_top_h3", c + Vector2i(-4, -3))
			try_place("wall_top_v3", c + Vector2i(-4, -2))
			try_place("wall_top_h3", c + Vector2i(1, 4))
			try_place("column_top", c + Vector2i(4, 2))
			try_place("column_top", c + Vector2i(-3, 3))
		1:
			build_camp(c + Vector2i(0, 5), 2, false)
		2:
			for k in 4:
				try_place(["grave_mound_0", "grave_slab_0", "grave_cross_0", "grave_mound_1"][k], c + Vector2i(-4 + k * 2, 3))
			try_place("statue_top", c + Vector2i(-1, -4), true)
		_:
			build_ring(c, "boulder_%s_%d" % [p, randi() % 3], 4.0, 5, "")
			try_place("lamp_top", c + Vector2i(-2, -2), true)


# ------------------------------------------------------------------ personaggi, diari, minimappa, viaggio
const NPCS := {
	"becchino": {"n": "IL BECCHINO", "spr": "necro", "tint": Color(0.7, 0.85, 0.7), "cost": 350, "up": "vigor",
		"lines": ["BECCHINO: Scavo tombe da una vita. Ora scavo solo per chi non si rialza.",
			"BECCHINO: Il Falciatore dorme sotto la cappella. Non svegliarlo senza una fiala in tasca.",
			"BECCHINO: Per 350 istanti ti insegno a incassare i colpi. Torna a trovarmi."]},
	"eremita": {"n": "L'EREMITA", "spr": "hunter", "tint": Color(0.75, 0.9, 0.75), "cost": 400, "up": "fiale",
		"lines": ["EREMITA: Gli alberi qui hanno occhi. Non fermarti sotto i rami.",
			"EREMITA: L'Impiccato vive nel covo a ovest. Era un uomo, un tempo.",
			"EREMITA: Ho una fiala in piu' per chi sa pagare: 400 istanti."]},
	"strega": {"n": "LA STREGA", "spr": "cultist", "tint": Color(0.6, 1.0, 0.7), "cost": 300, "up": "elisir",
		"lines": ["STREGA: La melma ricorda ogni volto che ha inghiottito.",
			"STREGA: Nelle caverne a sud vive la Madre. Non e' cattiva: ha solo fame.",
			"STREGA: Un elisir piu' forte, per 300 istanti. Non fare domande sugli ingredienti."]},
	"sacerdote": {"n": "IL SACERDOTE", "spr": "necro", "tint": Color(1.2, 1.0, 1.3), "cost": 500, "up": "armor",
		"lines": ["SACERDOTE: La cattedrale crollo' il giorno della benedizione sbagliata.",
			"SACERDOTE: Il gargoyle custode non e' di pietra: e' un voto spezzato.",
			"SACERDOTE: Posso benedire la tua armatura per 500 istanti."]},
	"eremita_ghiaccio": {"n": "L'ANACORETA", "spr": "hunter", "tint": Color(0.7, 0.9, 1.4), "cost": 450, "up": "ritmo",
		"lines": ["ANACORETA: Il gelo rallenta tutto, tranne i rimpianti.",
			"ANACORETA: Il Gigante siede sul trono di ghiaccio. Nessuno e' tornato a raccontarlo.",
			"ANACORETA: Insegno a respirare nel freddo: 450 istanti."]},
	"fabbro": {"n": "IL FABBRO", "spr": "hero", "tint": Color(1.3, 0.9, 0.7), "cost": 600, "up": "forza",
		"lines": ["FABBRO: Le forge non si spengono mai. Qualcosa sotto di loro le nutre.",
			"FABBRO: Nelle Forge profonde c'e' un Esattore. Tiene il secondo sigillo in pegno.",
			"FABBRO: Affilo la tua lama per 600 istanti. Il ferro non mente."]},
	"kurt": {"n": "KURT, LO SPEZIALE", "spr": "villager_a", "tint": Color(0.7, 0.95, 0.8)},      # sara' il Signore (STORIA.md)
	"messaggero": {"n": "UN PAESANO", "spr": "villager_c", "tint": Color(0.9, 0.85, 0.7)},
	"fuggiasco": {"n": "IL FUGGIASCO", "spr": "villager_a", "tint": Color(0.8, 0.65, 0.65)},
	"contadino_assalto": {"n": "IL CONTADINO", "spr": "villager_a", "tint": Color(0.85, 0.75, 0.55)},
	# citazioni dalla Guida galattica (guida.gd): la lastra "NON ANDARE NEL PANICO" e l'enigma del 42
	"scritta": {"n": "LA SCRITTA", "spr": "grave_slab_0", "tint": Color(1.25, 1.2, 0.8)},
	"pensiero": {"n": "PENSIERO PROFONDO", "spr": "grave_obelisk_0", "tint": Color(0.6, 0.9, 1.3)},
}
const PAGES := [
	"DIARIO DEL CUSTODE: Il Signore non volle morire, e la cenere fu il suo debito.",
	"PAGINA STRAPPATA: Hanno sigillato la cripta con tre chiavi di sangue.",
	"DIARIO: I morti non dormono nel cimitero; ascoltano la campana spezzata.",
	"LETTERA: Mia amata, la foresta ha preso i nostri figli. Gli alberi hanno occhi.",
	"CACCIATORE: L'Impiccato non e' un uomo: e' il peso di chi fu condannato.",
	"DIARIO: Nella palude la melma ricorda i volti di chi vi e' annegato.",
	"PAGINA: La strega non mente mai, ma non dice mai tutto.",
	"CRONACA: La cattedrale crollo' quando il vescovo benedisse il Signore.",
	"PREGHIERA INCISA: Dio, se ci ascolti, perdona chi dorme fra i morti.",
	"FABBRO: Le forge non si spengono. Qualcosa sotto di loro le alimenta.",
	"APPUNTI: L'Esattore delle Forge custodisce il secondo sigillo. Segna ogni colpo.",
	"LETTERA DAL GHIACCIO: Il Gigante veglia il trono. Nessuno e' tornato.",
	"PAGINA BRUCIATA: ...il Signore conosceva il tuo nome prima che nascessi. Lo scriveva come lo scrivi tu...",
	"ULTIMA PAGINA: Chi legge ha gia' perso piu' di quanto creda. Brucia, ma non fermarti.",
]
const BIOC := [Color(0.40, 0.33, 0.30), Color(0.25, 0.38, 0.40), Color(0.20, 0.30, 0.20), Color(0.25, 0.38, 0.28),
	Color(0.40, 0.35, 0.45), Color(0.70, 0.78, 0.90), Color(0.50, 0.25, 0.20)]


func free_near(c: Vector2i) -> Vector2i:
	for r in range(0, 7):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var cc := c + Vector2i(dx, dy)
				if is_floor(cc) and not block.has(cc) and not in_barn(cc) and (area != "world" or (cobble[idx(cc)] == 0 and road[idx(cc)] == 0)):
					return cc
	return c


## il fienile e' una grande struttura della vista 3D: la logica non deve mettergli dentro niente (non ci si arriva)
const BARN_KEEP := 7.5
func in_barn(c: Vector2i) -> bool:
	return area == "world" and barn_pos.x >= 0.0 and (Vector2(c) + Vector2(0.5, 0.5)).distance_to(barn_pos) < BARN_KEEP


## verso il villaggio dal fienile: l'asse lungo del granaio (il portone sta sul fianco, vedi W3DStructs._barn)
func barn_side() -> Vector2:
	return (Vector2(SEEDS[0]) - barn_pos).normalized()


## davanti al portone, in celle: dove puntano le frecce (il centro e' dentro i muri)
func barn_front() -> Vector2:
	var side := barn_side()
	return barn_pos + Vector2(-side.y, side.x) * 5.0


## appena il fienile ha il suo posto: gli oggetti di gioco rimasti nella sua area escono fuori, dal lato del villaggio
func clear_barn() -> void:
	if barn_pos.x < 0.0:
		return
	var away := (Vector2(SEEDS[0]) - barn_pos).normalized()
	for p in props.duplicate():
		if not is_instance_valid(p) or not (p is Prop) or not in_barn(p.cell):
			continue
		var spread := (Vector2(p.cell) - barn_pos) * 0.3      # restano sparsi come erano
		var to := free_near(Vector2i((barn_pos + away * (BARN_KEEP + 1.5) + spread).floor()))
		if in_barn(to):
			continue
		var blocking: bool = block.has(p.cell)
		block.erase(p.cell)
		p.cell = to
		p.position = cell_pos(to)
		if blocking:
			block[to] = true


func add_npc(id: String, c: Vector2i) -> Prop:
	var d: Dictionary = NPCS[id]
	var cc := free_near(c)
	var p := Prop.new()
	p.setup(d["spr"], cc)
	p.kind = "npc"
	p.npc_id = id
	p.spr.modulate = d["tint"]
	block[cc] = true
	ents.add_child(p)
	props.append(p)
	return p


func souls_ok(n: int) -> bool:
	return player.souls >= n


func talk(p: Prop) -> void:
	if p.npc_id == "fuggiasco":
		say(Story.ESCAPE_LINE)
		return
	if p.npc_id == "contadino_assalto":
		Story.talk_barn_farmer(self, p)
		return
	if p.npc_id == "messaggero":
		return
	if p.npc_id == "kurt":
		SvoltaCine.parla(self)
		return
	if p.npc_id == "scritta":
		Guida.read_sign(self)
		return
	if p.npc_id == "pensiero":
		Guida.open(self)
		return
	var d: Dictionary = NPCS[p.npc_id]
	var st: Dictionary = persist.get("npc", {})
	persist["npc"] = st
	var step: int = st.get(p.npc_id, 0)
	var bought: bool = persist["opened"].has("npc:" + p.npc_id)
	var lines: Array = d["lines"]
	if bought:
		var stock: Dictionary = persist.get("stock", {})
		persist["stock"] = stock
		if not stock.has(p.npc_id):
			stock[p.npc_id] = Rpg.make_weapon(randi_range(1, 2))
		if persist["opened"].has("npcw:" + p.npc_id):
			say(lines[step % 2])
			st[p.npc_id] = step + 1
			return
		var wp: Dictionary = Rpg.clean(stock[p.npc_id])
		var price := 400 + 350 * int(wp["r"])
		var ws: int = int(st.get(p.npc_id + "_w", 0))
		if ws == 0:
			say("%s: Ho %s [%s] per %d istanti.  %s" % [d["n"], Rpg.wname(wp), Rpg.RARITY[int(wp["r"])]["n"], price, Rpg.wdesc(wp)])
			st[p.npc_id + "_w"] = 1
		elif souls_ok(price):
			player.souls -= price
			persist["opened"]["npcw:" + p.npc_id] = true
			drop_loot(player.position + Vector2(0, 12), wp)
			snd("buy")
			say("%s: Eccola. Prendila da terra." % d["n"])
			save_game()
		else:
			say("%s: Servono %d istanti." % [d["n"], price])
		return
	if step < lines.size():
		say(lines[step])
		st[p.npc_id] = step + 1
		return
	if player.souls >= int(d["cost"]):
		player.souls -= int(d["cost"])
		player.rk[d["up"]] = player.r(d["up"]) + 1
		player.apply_stats()
		persist["opened"]["npc:" + p.npc_id] = true
		snd("buy")
		save_game()
		say("%s: ACQUISTATO  (%s)" % [d["n"], str(d["up"]).to_upper()])
	else:
		say("%s: Servono %d istanti." % [d["n"], int(d["cost"])])


func place_npcs_and_pages() -> void:
	add_npc("kurt", SEEDS[0] + Vector2i(7, -3))
	add_npc("becchino", SEEDS[1] + Vector2i(2, 10))
	add_npc("eremita", SEEDS[2] + Vector2i(-1, 4))
	add_npc("strega", SEEDS[3] + Vector2i(3, 2))
	add_npc("sacerdote", SEEDS[4] + Vector2i(0, 11))
	add_npc("eremita_ghiaccio", SEEDS[5] + Vector2i(-4, 7))
	add_npc("fabbro", SEEDS[6] + Vector2i(-3, 3))
	# dalla Guida galattica (guida.gd): la scritta appena fuori dalla prigione e al primo falo', e il computer del 42 al cimitero
	add_npc("scritta", ENTR["d0"] + Vector2i(4, 2))
	add_npc("scritta", SEEDS[0] + Vector2i(-7, 5))
	add_npc("pensiero", SEEDS[1] + Vector2i(-9, 5))
	# pagine di diario: due per regione
	var i := 0
	var placed: Array[Vector2i] = []      # mai due pagine vicine (17 dic: comparivano a pochi passi una dall'altra)
	for si in SEEDS.size():
		for k in 2:
			var hidden := si == 0 and area == "world"      # le pagine del villaggio: nascoste e lontane dalla piazza, vanno cercate
			for att in (200 if hidden else 40):
				var c: Vector2i = SEEDS[si] + Vector2i(randi_range(-14, 14), randi_range(-14, 14))
				if hidden:
					c = SEEDS[0] + Vector2i(randi_range(-48, 48), randi_range(-48, 48))
					var dv := Vector2(c - SEEDS[0]).length()
					if dv < 24.0 or dv > 46.0 or in_barn(c) or (att < 150 and not _page_hidden_ok(c)):
						continue
				var too_near := false
				for pc in placed:
					if Vector2(pc - c).length() < (30.0 if hidden else 16.0):
						too_near = true
						break
				if too_near and att < (190 if hidden else 35):      # negli ultimi tentativi ci si accontenta
					continue
				if not is_floor(c) or reach[idx(c)] != 1 or block.has(c) or cobble[idx(c)] == 1 or road[idx(c)] == 1:
					continue
				if persist["opened"].has(key(c)):
					break
				var pr := Prop.new()
				pr.setup_top("page_top", c, Vector2i(1, 1))
				pr.kind = "page"
				pr.page_i = i
				placed.append(c)
				ents.add_child(pr)
				props.append(pr)
				Game.make_light(pr, Vector2(6, -6), Color(1.0, 0.9, 0.6), 0.5, 0.5)
				break
			i += 1


## luogo appartato per la pagina del villaggio: niente strada o selciato attorno, lontano da fuochi e fienile
func _page_hidden_ok(c: Vector2i) -> bool:
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var cc := c + Vector2i(dx, dy)
			if not is_floor(cc) or road[idx(cc)] == 1 or cobble[idx(cc)] == 1:
				return false
	for g in props:
		if g.kind == "bonfire" and Vector2(g.cell).distance_to(Vector2(c)) < 14.0:
			return false
	return true


func collect_pages() -> void:
	for p in props.duplicate():
		if p.kind == "page" and p.position.distance_to(player.position) < 14.0:
			props.erase(p)
			persist["opened"][key(p.cell)] = true
			pages_found += 1
			Journal.note(self, "PAGINA DI DIARIO", PAGES[p.page_i % PAGES.size()])
			snd("page")
			say(PAGES[p.page_i % PAGES.size()] + page_hint())
			msg_t = 9.0
			p.queue_free()


func init_minimap() -> void:
	seen.resize(Game.MW * Game.MH)
	seen.fill(0)
	mm_img = Image.create(Game.MW, Game.MH, false, Image.FORMAT_RGBA8)
	mm_img.fill(Color(0, 0, 0, 0))
	# il mondo ricorda le zone gia' esplorate (anche dopo aver ricaricato la partita)
	if area == "world" and seen_load.size() == Game.MW * Game.MH:
		seen = seen_load.duplicate()
		seen_load = PackedByteArray()
		for y in Game.MH:
			for x in Game.MW:
				if seen[y * Game.MW + x] != 0:
					mm_img.set_pixel(x, y, mm_color(Vector2i(x, y)))
	mm_tex = ImageTexture.create_from_image(mm_img)


## esplorazione del mondo, anche mentre si e' in un dungeon (il mondo e' messo da parte)
func world_seen() -> PackedByteArray:
	if area == "world":
		return seen
	if not world_cache.is_empty():
		return world_cache.get("seen", PackedByteArray())
	return seen_load


## BERSAGLI DA SEGUIRE: obiettivo principale (oro) e missioni dei paesani (verde), nell'area attuale
func obj_targets() -> Array:
	var out: Array = []
	if run_mode or area == "" or area.begins_with("int|"):
		return out
	var gold := Color(1.0, 0.85, 0.25)
	var green := Color(0.45, 1.0, 0.7)
	if area == "world":
		var jt: Variant = journey_target()
		if barn_pos.x >= 0.0 and Story.barn_status(self) in ["march", "active", "final"]:
			if Story.barn_status(self) == "active" and int(Story.flags(self).get(BarnMission.FIRE, 0)) == 1:
				out.append({"p": BarnMission.fire_pos(self) * 16.0, "c": Color(1.0, 0.45, 0.1), "n": "FUOCO"})
			else:
				out.append({"p": barn_front() * 16.0, "c": Color(1.0, 0.8, 0.4), "n": "FIENILE"})
		if is_instance_valid(BarnMission.boss) and Story.barn_status(self) == "active":
			out.append({"p": BarnMission.boss.position, "c": Color(1.0, 0.25, 0.2), "n": "CAPOBRANCO"})
		var dvc: Variant = Story.device_cell(self)
		if journey_step() == Missions.BARN_STAGE and Story.barn_status(self) == "approach":
			for p in props:
				if p.kind == "npc" and p.npc_id == "contadino_assalto":
					out.append({"p": p.position, "c": gold, "n": "IL CONTADINO"})
					break
		elif dvc != null:
			out.append({"p": (dvc as Vector2) * 16.0, "c": Color(0.75, 0.5, 1.0), "n": "APPARECCHIO"})
		elif persist["bosses"].has("boss_jailer") and not Story.village_free(self):
			var foes: Array = [] if not Story.is_done(self, W3DCine.FLAG) else Story.invaders(self).filter(func(f): return not bool(f["locked"]))      # prima del rapimento Kilgore non sa dei mostri: solo le luci
			var near_village: bool = player.position.distance_to(cell_pos(SEEDS[0])) < Story.INV_NEAR * 16.0
			if not foes.is_empty() and (near_village or foes.size() <= Story.INV_FEW):
				foes.sort_custom(func(a, b): return player.position.distance_squared_to(a["p"]) < player.position.distance_squared_to(b["p"]))
				for foe in foes:
					out.append({"p": foe["p"], "c": Color(1.0, 0.3, 0.22), "n": "MOSTRO", "inv": true})
			else:
				out.append({"p": cell_pos(SEEDS[0]), "c": gold, "n": "VILLAGGIO" if Story.is_done(self, W3DCine.FLAG) else "LUCI"})      # la freccia guida al villaggio invaso
		elif jt != null:
			if not (Story.barn_status(self) in ["march", "active", "final"]):      # il fienile ha gia' la sua freccia
				out.append({"p": jt, "c": gold, "n": "OBIETTIVO", "ufo": str(Missions.stage(self).get("id", "")) == "radura" and StoryClock.on(self)})
		elif journey_step() >= JOURNEY_N and not Campaign.on(self):
			var g := main_gate()
			if g != "" and ENTR.has(g):
				out.append({"p": cell_pos(ENTR[g]), "c": gold, "n": str(DUNS[g]["n"])})
		if stain != null:
			out.append({"p": stain.position, "c": Color(0.45, 1.0, 0.7), "n": "I TUOI ISTANTI"})
		if Story.urgent(self):
			return out      # una cosa alla volta: niente frecce degli incarichi finche' c'e' un'urgenza
		for site_id in StoryBeats.open_sites(self):
			out.append({"id": site_id, "p": StoryBeats.site_pos(self, site_id), "c": green, "n": "IL FRATELLO SCOMPARSO" if site_id == "paesano" else "TRACCIA"})
		if CastelloIngresso.noto(self) and not CastelMalora.fatto(self, "fine") and CastelloIngresso.posto(self) != Vector2.INF:
			out.append({"id": CastelMalora.KEY, "p": CastelloIngresso.posto(self), "c": green, "n": "CASTEL MALORA"})
		if StoryBeats.waiting(self):
			var offers: Array = StoryBeats.offered_quests(self)
			offers.sort_custom(func(a, b): return player.position.distance_squared_to(a.position) < player.position.distance_squared_to(b.position))
			for v in offers.slice(0, 3):
				if v.visible:
					out.append({"id": "offerta:" + str(v.nm), "p": v.position, "c": green, "n": "INCARICO: " + str(v.nm)})
		var q: Dictionary = qp()
		for qid in q:
			if q[qid]["st"] != "active" or not quest_defs.has(qid):
				continue
			var d: Dictionary = quest_defs[qid]
			var tp: Variant = null
			if quest_complete(qid):
				for v in villagers:
					if is_instance_valid(v) and v.qid == qid:
						tp = v.position
				if tp == null and d.has("gpos"):
					tp = d["gpos"]
			else:
				match str(d["type"]):
					"fetch", "poi_fetch", "poi_find", "poi_clear":
						tp = cell_pos(d["tcell"])
					"clear":
						tp = d["tpos"]
					"visit":
						for a in arenas:
							if a["def"]["id"] == d["target"]:
								tp = a["pos"]
			if tp != null:
				var tn := str(d["giver"]) if quest_complete(qid) else str(d["txt"])
				if not quest_complete(qid) and d["type"] == "poi_clear" and pois[int(d["poi_id"])].get("built", false):
					tn += " (RIMASTI %d)" % poi_left(pois[int(d["poi_id"])])
				out.append({"id": qid, "p": tp, "c": green, "n": tn})
	elif DUNS.has(area):
		if boss_kind != "" and not persist["bosses"].has(boss_kind):
			out.append({"p": boss_pos, "c": gold, "n": "CUSTODE"})
	return Journal.metti_davanti(self, out)


## il dungeon dell'obiettivo principale (stesso ordine del testo dell'obiettivo)
func main_gate() -> String:
	if not persist["bosses"].has("boss_jailer"):
		return "d0"
	if guardians >= 3:
		return "dF"
	if not persist["bosses"].has("boss_wraith"):
		return "d1"
	if not persist["bosses"].has("boss_gargoyle"):
		return "d2"
	if not persist["bosses"].has("boss_forge"):
		return "d3"
	return ""


## BESTIARIO: un nemico entra nelle schede quando lo incontri; si contano anche le uccisioni
func beast_note(kind: String, killed := false) -> void:
	if run_mode or kind == "camp_part" or kind == "ooze_small":
		return
	if not persist.has("bestiary"):
		persist["bestiary"] = {}
	var b: Dictionary = persist["bestiary"]
	if not b.has(kind):
		b[kind] = 0
		if kind != "rat":
			popup(player.position + Vector2(0, -30), "BESTIARIO: NUOVA SCHEDA", Color(0.85, 0.75, 1.0))
	if killed:
		b[kind] = int(b[kind]) + 1


func open_bestiary() -> void:
	Bestiary.aggiorna(self)
	state = "bestiary"
	snd("page")


func open_map() -> void:
	if mm_tex == null:
		return
	map_zoom = 0
	map_pan = Vector2.ZERO
	state = "map"
	snd("page")


func mm_color(c: Vector2i) -> Color:
	var i := idx(c)
	if area == "world":
		if water[i] == 1:
			return Color(0.12, 0.25, 0.38)
		if bridge[i] == 1:
			return Color(0.5, 0.35, 0.2)
		if grid[i] == 0:
			return Color(0.07, 0.07, 0.09)
		if cobble[i] == 1:
			return Color(0.45, 0.43, 0.5)
		if road[i] == 1:
			return Color(0.56, 0.42, 0.24)
		return BIOC[biome[i]]
	if grid[i] == 0:
		return Color(0.07, 0.06, 0.09)
	return Color(0.32, 0.29, 0.38)


var mm_visto: Array = []
var mm_dove := Vector2i.ZERO


func update_minimap(real: float) -> void:
	mm_t -= real
	if mm_t > 0.0 or mm_img == null:
		return
	mm_t = 0.2
	var pc := Vector2i(floori(player.position.x / Game.TS), floori(player.position.y / Game.TS))
	if mm_visto == [mm_img, area] and (pc - mm_dove).length_squared() < 9:
		return      # si vede molto piu' lontano di tre celle: inutile rileggere tutto a ogni passo
	mm_visto = [mm_img, area]
	mm_dove = pc
	var dirty := false
	var rad := 24 if (skin != null and is_instance_valid(skin)) else 10     # in 3D si vede molto piu' lontano: la mappa si rivela di conseguenza
	for dy in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			if dx * dx + dy * dy > rad * rad:
				continue
			var c := pc + Vector2i(dx, dy)
			if inb(c) and seen[idx(c)] == 0:
				seen[idx(c)] = 1
				mm_img.set_pixelv(c, mm_color(c))
				dirty = true
	if dirty:
		mm_tex.update(mm_img)


func open_travel() -> void:
	travel_list = []
	for k in persist["fires"].keys():
		var ks: String = k
		if ks.begins_with("world:"):
			var parts := ks.substr(6).split(",")
			travel_list.append(Vector2i(int(parts[0]), int(parts[1])))
	if travel_list.size() < 2:
		say("NON CONOSCI ALTRI ACCAMPAMENTI")
		return
	travel_sel = 0
	state = "travel"


func travel_label(c: Vector2i) -> String:
	return "%s  (%d, %d)" % [Game.BIO[biome[idx(c)]]["n"] if area == "world" else "ACCAMPAMENTO", c.x, c.y]


func travel_to(c: Vector2i) -> void:
	state = "fade"
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.35)
	tw.tween_callback(_do_travel.bind(c))
	tw.tween_property(fade, "color:a", 0.0, 0.4)
	tw.tween_callback(func(): if state == "fade": state = "play")


func _do_travel(c: Vector2i) -> void:
	ensure_area(cell_pos(c), 2)
	if area != "world":
		build_area("world")
	last_fire = {"area": "world", "cell": c}
	player.position = cell_pos(c) + Vector2(0, 18)
	player.cam.reset_smoothing()
	spawn_all()
	say(Game.BIO[biome[idx(c)]]["n"])


# ------------------------------------------------------------------ INTERNI DEGLI EDIFICI
const INTERIORS := {
	"house": {"n": "CASA ABBANDONATA", "rows": [12], "rooms": 2, "rw": [7, 10], "rh": [6, 8], "amb": Color(0.22, 0.16, 0.14),
		"pool": ["zombie", "rat", "skeleton", "ghoul"]},
	"chapel": {"n": "CAPPELLA IN ROVINA", "rows": [3], "rooms": 2, "rw": [8, 11], "rh": [9, 12], "amb": Color(0.18, 0.13, 0.24),
		"pool": ["cultist", "skeleton", "wraith"]},
	"mausoleum": {"n": "MAUSOLEO", "rows": [0, 1], "rooms": 3, "rw": [6, 8], "rh": [5, 7], "amb": Color(0.13, 0.14, 0.2),
		"pool": ["skeleton", "ghoul", "wraith"]},
	"tower": {"n": "TORRE", "rows": [0], "rooms": 3, "rw": [6, 7], "rh": [6, 7], "amb": Color(0.17, 0.15, 0.2),
		"pool": ["skel_archer", "gargoyle", "skeleton"]},
	"archive": {"n": "ARCHIVIO DEI SIGILLI", "rows": [12], "rooms": 3, "rw": [9, 11], "rh": [7, 9], "amb": Color(0.2, 0.15, 0.12),
		"pool": ["wraith", "cultist", "summoner", "skeleton"]},
	"sanatorium": {"n": "SANATORIO DI VETRO", "rows": [3], "rooms": 3, "rw": [9, 11], "rh": [7, 9], "amb": Color(0.17, 0.2, 0.26),
		"pool": ["plague_doc", "zombie", "ghoul", "wraith"]},
	"smithy": {"n": "FUCINA", "rows": [0], "rooms": 2, "rw": [7, 9], "rh": [6, 7], "amb": Color(0.26, 0.14, 0.1),
		"pool": ["imp", "skeleton", "ooze"]},
}
const INT_CHAMP := {"archive": ["summoner", "reaper"], "sanatorium": ["plague_doc", "abomination"], "house": ["reaper", "summoner"], "chapel": ["reaper", "summoner", "knight_fallen"],
	"mausoleum": ["reaper", "abomination", "knight_fallen"], "tower": ["knight_fallen", "frost_mage"], "smithy": ["berserker"]}


func in_settlement(c: Vector2i) -> bool:
	for pr in [[0, 31.0], [2, 14.0], [3, 26.0], [5, 12.0]]:
		if Vector2(c).distance_to(Vector2(SEEDS[int(pr[0])])) < float(pr[1]):
			return true
	return false


func interior_def(a: String) -> Dictionary:
	var parts := a.split("|")
	var base: Dictionary = (INTERIORS[parts[1]] as Dictionary).duplicate()
	if parts.size() >= 4 and parts[1] == "house" and in_settlement(Vector2i(int(parts[2]), int(parts[3]))):
		base["safe"] = true
		base["n"] = "CASA DEL VILLAGGIO"
	base["type"] = parts[1]
	base["boss"] = ""
	base["mult"] = 1.3
	base["bio"] = 0
	base["mw"] = 46
	base["mh"] = 36
	return base


func room_kind(ty: String, i: int) -> String:
	match ty:
		"house":
			if i == 0:
				return "cucina"
			if i == 1:
				return "camera"
			return ["dispensa", "studio", "laboratorio"][randi() % 3]
		"chapel":
			return "navata" if i == 0 else "sacrestia"
		"mausoleum":
			return ["cripta", "ossario", "cripta"][i % 3]
		"tower":
			return ["guardia", "alloggio", "vedetta"][i % 3]
	if ty == "archive":
		return ["sala_lettura", "scrittorio", "sala_lettura"][i % 3]
	if ty == "sanatorium":
		return ["camerata", "sala_cure", "camerata"][i % 3]
	return "fucina" if i == 0 else "alloggio"


## una cella di pavimento che collega questa stanza a un'altra (porta, corridoio): davanti non si mette mai niente
func blocks_opening(c: Vector2i, f: Vector2i) -> bool:
	for dy in f.y:
		for dx in f.x:
			var cc := Vector2i(c.x + dx, c.y + dy)
			if not inb(cc):
				return true
			var ri: int = room_of[idx(cc)]
			for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = cc + dv
				if inb(n) and is_floor(n) and room_of[idx(n)] != ri:
					return true
	return false


## oggetto addossato a una parete (N, S, W, E) alla posizione `along`: se tra l'oggetto e il muro resta un vuoto lo avvicina al muro
func wp(name: String, inner: Rect2i, side: String, along: int) -> Prop:
	var f := tex_fp(name)
	var c := Vector2i.ZERO
	var dv := Vector2i.ZERO
	match side:
		"N":
			c = Vector2i(inner.position.x + along, inner.position.y)
			dv = Vector2i(0, -1)
		"S":
			c = Vector2i(inner.position.x + along, inner.end.y - f.y)
			dv = Vector2i(0, 1)
		"W":
			c = Vector2i(inner.position.x, inner.position.y + along)
			dv = Vector2i(-1, 0)
		_:
			c = Vector2i(inner.end.x - f.x, inner.position.y + along)
			dv = Vector2i(1, 0)
	for k in 3:
		var gap := false
		for t in (f.x if dv.y != 0 else f.y):
			var bc := Vector2i.ZERO
			if dv.y < 0:
				bc = Vector2i(c.x + t, c.y - 1)
			elif dv.y > 0:
				bc = Vector2i(c.x + t, c.y + f.y)
			elif dv.x < 0:
				bc = Vector2i(c.x - 1, c.y + t)
			else:
				bc = Vector2i(c.x + f.x, c.y + t)
			if is_floor(bc) and not block.has(bc):
				gap = true
		if gap and area_free(c + dv, f):
			c += dv
		else:
			break
	if blocks_opening(c, f):
		return null
	return try_place(name, c)


## distribuisce fino a `count` oggetti lungo una parete, uno accanto all'altro
func spread(name: String, inner: Rect2i, side: String, count: int) -> void:
	var f := tex_fp(name)
	var horiz := side == "N" or side == "S"
	var length: int = inner.size.x if horiz else inner.size.y
	var step: int = f.x if horiz else f.y
	var slots: Array = []
	for a in range(0, length - step + 1, step):
		slots.append(a)
	slots.shuffle()
	var n := 0
	for a in slots:
		if n >= count:
			break
		if wp(name, inner, side, a) != null:
			n += 1


func decor(name: String, c: Vector2i) -> void:
	var p := Prop.new()
	p.setup_top(name, c, tex_fp(name), true)
	p.z_index = -2
	p.set_meta("via", "decor")
	ents.add_child(p)


func table_set(cx: int, cy: int) -> void:
	try_place("table_top", Vector2i(cx - 1, cy))
	try_place("chair_top", Vector2i(cx - 1, cy - 1))
	try_place("chair_top", Vector2i(cx, cy + 1))
	try_place("chair_top", Vector2i(cx - 2, cy))


func corner_lamps(inner: Rect2i, both := true) -> void:
	if not blocks_opening(inner.position, Vector2i.ONE):
		try_place("lamp_top", inner.position, true)
	if both and not blocks_opening(Vector2i(inner.end.x - 1, inner.position.y), Vector2i.ONE):
		try_place("lamp_top", Vector2i(inner.end.x - 1, inner.position.y), true)


## stesso oggetto (lampione, colonna...) in tutti e quattro gli angoli della stanza: simmetria, non a caso
func corner_set(name: String, inner: Rect2i, fx := false) -> void:
	for c in [inner.position, Vector2i(inner.end.x - 1, inner.position.y), Vector2i(inner.position.x, inner.end.y - 1), Vector2i(inner.end.x - 1, inner.end.y - 1)]:
		if not blocks_opening(c, Vector2i.ONE):
			try_place(name, c, fx)


## gruppo di casse/barili/sacchi in un angolo (0 NO, 1 NE, 2 SO, 3 SE)
func corner_cluster(inner: Rect2i, corner: int, names: Array, n: int) -> void:
	var sx := 1 if corner % 2 == 0 else -1
	var sy := 1 if corner < 2 else -1
	var c0 := Vector2i(inner.position.x if sx > 0 else inner.end.x - 1, inner.position.y if sy > 0 else inner.end.y - 1)
	var offs := [Vector2i(0, 0), Vector2i(sx, 0), Vector2i(0, sy), Vector2i(sx, sy)]
	for k in mini(n, 4):
		var nm: String = names[randi() % names.size()]
		var c: Vector2i = c0 + offs[k]
		if not blocks_opening(c, tex_fp(nm)):
			try_place(nm, c)


## sedie accanto a un oggetto (camino, tavolo): davanti e di lato
func chairs_near(p: Prop, count: int) -> void:
	if p == null:
		return
	var f := tex_fp(p.kind)
	var spots := [Vector2i(p.cell.x + f.x / 2, p.cell.y + f.y), Vector2i(p.cell.x - 1, p.cell.y + f.y), Vector2i(p.cell.x + f.x, p.cell.y + f.y)]
	var n := 0
	for s in spots:
		if n >= count:
			break
		if not blocks_opening(s, Vector2i.ONE) and try_place("chair_top", s) != null:
			n += 1


func place_chest(inner: Rect2i) -> void:
	for att in 30:
		var c := Vector2i(inner.position.x + randi() % inner.size.x, inner.position.y if randf() < 0.7 else inner.end.y - 1)
		if is_floor(c) and not block.has(c) and not reserved.has(c):
			add_prop("chest", c)
			return
	var cc := rand_cell(inner)
	if cc != Vector2i(-1, -1):
		add_prop("chest", cc)


func furnish(ty: String, i: int, r: Rect2i, inner: Rect2i) -> void:
	var kind := room_kind(ty, i)
	var cx := center(r).x
	var cy := center(r).y
	var iw := inner.size.x
	var rug := "rug_top_%d" % (randi() % 3)
	match kind:
		"sala_lettura":
			spread("shelf_top", inner, "N", 4)
			spread("shelf_top", inner, "W", 2)
			spread("shelf_top", inner, "E", 2)
			table_set(cx, cy)
			decor(rug, Vector2i(cx - 2, cy - 1))
			corner_lamps(inner)
		"scrittorio":
			spread("shelf_top", inner, "N", 3)
			table_set(cx, cy - 1)
			wp("table_top", inner, "W", 2)
			wp("table_top", inner, "E", 2)
			corner_lamps(inner)
			if i == rooms.size() - 1 or i == 1:
				drop_loot(cell_pos(Vector2i(cx, cy + 2)), loot_tome())
		"camerata":
			spread("bed_top", inner, "N", 3)
			spread("bed_top", inner, "S", 2)
			wp("table_top", inner, "E", 2)
			corner_lamps(inner, false)
		"sala_cure":
			try_place("cauldron_top", Vector2i(cx - 1, cy), true)
			table_set(cx + 2, cy)
			spread("shelf_top", inner, "N", 3)
			spread("wardrobe_top", inner, "W", 1)
			corner_lamps(inner)
			if randf() < 0.35:
				drop_loot(cell_pos(Vector2i(cx, cy + 3)), Rpg.random_weapon([40, 45, 14, 1]))
		"cucina":
			chairs_near(wp("hearth_top", inner, "N", clampi(iw / 2 - 1, 0, maxi(iw - 2, 0))), 2)
			spread("shelf_top", inner, "N", 1)
			wp("cauldron_top", inner, "N", 0)
			table_set(cx, cy)
			decor(rug, Vector2i(cx - 2, cy - 1))
			spread("barrel_top", inner, "S", 2)
			spread("crate_top", inner, "S", 1)
			spread("sack_top", inner, "W", 2)
		"camera":
			var bed := wp("bed_top", inner, "N", randi() % maxi(1, iw - 1))
			if bed != null:
				decor(rug, bed.cell + Vector2i(-1, 2))
			spread("wardrobe_top", inner, "N", 1)
			wp("table_top", inner, "W" if randf() < 0.5 else "E", 1 + randi() % 2)
			corner_lamps(inner, false)
			spread("sack_top", inner, "S", 1)
		"dispensa":
			spread("barrel_top", inner, "N", 4)
			spread("crate_top", inner, "W", 3)
			spread("sack_top", inner, "E", 3)
			spread("shelf_top", inner, "S", 1)
		"studio":
			spread("shelf_top", inner, "N", 3)
			table_set(cx, cy)
			decor(rug, Vector2i(cx - 2, cy - 1))
			corner_lamps(inner)
		"laboratorio":
			try_place("cauldron_top", Vector2i(cx - 1, cy), true)
			try_place("cauldron_top", Vector2i(cx + 1, cy - 1), true)
			spread("shelf_top", inner, "N", 2)
			wp("table_top", inner, "E", 1)
			try_place("skullpile", Vector2i(inner.position.x, inner.end.y - 1))
			corner_lamps(inner, false)
		"navata":
			try_place("altar", Vector2i(cx, inner.position.y))
			try_place("lamp_top", Vector2i(cx - 2, inner.position.y), true)
			try_place("lamp_top", Vector2i(cx + 2, inner.position.y), true)
			for y in range(inner.position.y + 3, inner.end.y - 2, 2):
				try_place("pew_top", Vector2i(inner.position.x + 1, y))
				try_place("pew_top", Vector2i(inner.end.x - 4, y))
			spread("statue_top", inner, "W", 1)
			spread("statue_top", inner, "E", 1)
		"sacrestia":
			spread("shelf_top", inner, "N", 2)
			spread("wardrobe_top", inner, "N", 1)
			table_set(cx, cy)
			spread("crate_top", inner, "S", 2)
			corner_lamps(inner, false)
		"cripta":
			for y in range(inner.position.y + 1, inner.end.y - 1, 2):
				try_place("tomb", Vector2i(inner.position.x + 1, y))
				try_place("tomb", Vector2i(inner.end.x - 2, y))
			corner_lamps(inner)
		"ossario":
			spread("skullpile", inner, "N", 3)
			spread("coffin", inner, "W", 2)
			spread("coffin", inner, "E", 2)
			corner_lamps(inner, false)
		"guardia":
			wp("rack_top", inner, "N", 0)
			wp("rack_top", inner, "N", maxi(0, iw - 2))
			table_set(cx, cy)
			spread("barrel_top", inner, "S", 2)
			corner_lamps(inner, false)
		"alloggio":
			spread("bed_top", inner, "N", 2)
			spread("wardrobe_top", inner, "N", 1)
			wp("table_top", inner, "E", 1)
			decor(rug, Vector2i(cx - 1, cy))
			corner_lamps(inner, false)
		"vedetta":
			try_place("column_top", Vector2i(cx, cy - 1))
			spread("crate_top", inner, "S", 2)
			spread("barrel_top", inner, "E", 2)
			corner_lamps(inner)
		_:  # fucina
			chairs_near(wp("hearth_top", inner, "N", clampi(iw / 2 - 1, 0, maxi(iw - 2, 0))), 1)
			try_place("anvil_top", Vector2i(cx, inner.position.y + 3))
			wp("rack_top", inner, "N", 0)
			if i == 0 and randf() < 0.5:
				drop_loot(cell_pos(Vector2i(inner.position.x + 1, inner.position.y + 2)), Rpg.random_weapon([30, 50, 18, 2]))
			spread("barrel_top", inner, "E", 2)
			spread("sack_top", inner, "W", 2)
			corner_lamps(inner, false)


func interior_ratio() -> float:
	var start := exit_cell + Vector2i(0, -1)
	var seen := {start: true}
	var q: Array = [start]
	var qi := 0
	while qi < q.size():
		var c: Vector2i = q[qi]
		qi += 1
		for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nc: Vector2i = c + dv
			if is_floor(nc) and not block.has(nc) and not seen.has(nc):
				seen[nc] = true
				q.append(nc)
	var total := 0
	for y in Game.MH:
		for x in Game.MW:
			var cc := Vector2i(x, y)
			if is_floor(cc) and not block.has(cc):
				total += 1
	return float(seen.size()) / maxf(1.0, float(total))


## nessuna tasca irraggiungibile: se l'arredo chiude zone, toglie i mobili piazzati per ultimi
func fix_interior() -> void:
	for it in 60:
		if interior_ratio() >= 0.98 or furn.is_empty():
			return
		var f: Array = furn.pop_back()
		for c in f[1]:
			block.erase(c)
		(f[0] as Node).queue_free()


func populate_interior() -> void:
	var ty: String = dun["type"]
	var start := rooms[0]
	exit_cell = Vector2i(center(start).x, start.end.y - 1)
	for ry in range(-3, 1):
		for rx in range(-1, 2):
			reserved[exit_cell + Vector2i(rx, ry)] = true
	for cc0 in carved:
		reserved[cc0] = true
	_uscita_interno(exit_cell)
	var pool: Array = dun["pool"]
	for i in rooms.size():
		var r := rooms[i]
		var inner := r.grow(-1)
		furnish(ty, i, r, inner)
		if i == rooms.size() - 1:
			place_chest(inner)
		var n := randi_range(1, 3) if i > 0 else (1 if randf() < 0.5 else 0)
		if dun.get("safe", false):
			n = 0
		for k in n:
			var cc2 := rand_cell(inner)
			if cc2 != Vector2i(-1, -1) and (i > 0 or cc2.y < r.end.y - 4):
				spawns.append({"k": pool[randi() % pool.size()], "pos": cell_pos(cc2), "mult": 1.3, "elite": false, "tint": Color.WHITE})
	fix_interior()
	if dun.get("safe", false):
		for fe in furn:
			var bp: Prop = fe[0]
			if bp.kind == "bed_top":
				props.append(bp)
	var cl: Array = INT_CHAMP[ty]
	if (ty != "house" or randf() < 0.3) and not dun.get("safe", false):
		var cc3 := rand_cell(rooms[rooms.size() - 1].grow(-1))
		if cc3 != Vector2i(-1, -1):
			spawns.append({"k": cl[randi() % cl.size()], "pos": cell_pos(cc3), "mult": 1.2, "elite": false, "tint": Color.WHITE})
	spawn_all()


func _uscita_interno(c: Vector2i) -> void:
	var ex := Prop.new()
	ex.setup_top("door_top", c, Vector2i(1, 1))
	ex.kind = "exit"
	ex.cell = c
	ex.set_meta("via", "uscita")
	ents.add_child(ex)
	props.append(ex)
	Game.make_light(ex, Vector2(8, -6), Color(1.0, 0.8, 0.5), 1.6, 0.7)


# ------------------------------------------------------------------ AREE COME SCENE
## AREE (5 dic): interni e dungeon sono scene di Godot, scenes/aree/<area>.tscn (scritte da --cuociaree). Se la scena c'e',
## l'area si costruisce da li' e non si genera piu':
##   Pianta (GridMap, nella vista 3D): le celle dipinte sono pavimento, quelle vuote muro;
##   Oggetti: un'immagine per oggetto (angolo in alto a sinistra = la sua cella), spostala, copiala o cancellala;
##     la meta "via" dice come si mette (add_prop, try_place, decor, uscita), "dest" dove porta un portale;
##   Torce: Marker3D sulle celle di muro con la torcia;
##   Nemici: uno per nemico (meta k, mult, elite, tint);
##   meta della radice: stanze (rooms), temi delle stanze (themes), boss, uscita.
const AREE_DIR := "res://scenes/aree/"


func area_file(a: String) -> String:
	return AREE_DIR + a.replace("|", "_") + ".tscn"


var aree_spente := false      # prove: costruisce come prima, senza scene
var area_arredi_on := false    # l'area viene da una scena con il nodo Arredi3D: gli arredi 3D li decide la scena
var area_look: Dictionary = {}    # aspetto dell'area, dai metadati "look_*" della radice della scena (luci, colori, stile prigione)
var area_arredi: Array = []    # voci {k, x, z, yaw, st, os} (celle)
var area_temi: Array = []      # tema 3D di ogni stanza (0 cripta, 1 tesoro, 2 prigione, 3 santuario, 4 magazzino); vuoto = dal codice


## firma di un'area costruita (prove: scena e generazione devono coincidere)
func area_firma() -> String:
	var ks: Array = []
	for p in ents.get_children():
		if p is Prop and not (p as Node).is_queued_for_deletion():
			ks.append("%s@%s" % [(p as Prop).kind, str((p as Prop).cell)])
	ks.sort()
	var sp: Array = []
	for e: Dictionary in spawns:
		sp.append("%s@%s" % [e["k"], str(e["pos"])])
	sp.sort()
	var fl := 0
	for v in grid:
		fl += int(v == 1)
	var nt := 0
	for nd in area_nodes:
		if is_instance_valid(nd) and (nd as Node).has_meta("torcia") and not (nd as Node).is_queued_for_deletion():
			nt += 1
	return "%s|%s|%d|%d|%s|%s|%s|%s" % [hash(ks), hash(sp), fl, nt, str(rooms), str(themes), boss_kind, str(exit_cell)]


func area_da_scena(a: String) -> bool:
	area_arredi_on = false
	area_arredi = []
	area_temi = []
	area_look = {}
	var path := area_file(a)
	if aree_spente or not ResourceLoader.exists(path):
		return false
	var ps := ResourceLoader.load(path) as PackedScene
	if ps == null:
		return false
	var root := ps.instantiate()
	carved.clear()
	area_temi = (root.get_meta("temi", []) as Array).duplicate()
	area_look = {}
	for lk in root.get_meta_list():
		if str(lk).begins_with("look_"):
			area_look[str(lk).substr(5)] = root.get_meta(lk)
	var arr := root.get_node_or_null("Arredi3D")
	area_arredi_on = arr != null
	area_arredi = []
	if arr != null:
		for n in arr.get_children():
			if not (n is Node3D) or not (n as Node3D).visible or not n.has_meta("k"):
				continue
			var q := Vector2((n as Node3D).position.x, (n as Node3D).position.z)
			area_arredi.append({"k": str(n.get_meta("k")), "x": q.x, "z": q.y, "yaw": (n as Node3D).rotation.y,
				"st": str(n.get_meta("st", "0")), "os": str(n.get_meta("os", "0")), "par": _par_meta(n)})
	if OS.get_cmdline_user_args().has("--prigionepezzi") and a == "d0":      # prova del kit della prigione: tutti i pezzi nella prima stanza
		area_arredi_on = true
		for e: Array in [["cella_sbarre", 11.5, 24.6, 0.0], ["porta_cella", 15.5, 24.5, 0.0], ["ceppi_muro", 19.0, 24.5, 0.0], ["scheletro_incatenato", 21.2, 24.5, 0.0],
				["branda", 10.0, 29.5, 0.0], ["secchio", 12.0, 29.8, 0.0], ["grata_scolo", 14.5, 27.5, 0.0], ["pozza_acqua", 17.5, 28.0, 0.0], ["paglia_marcia", 20.0, 29.0, 0.0]]:
			area_arredi.append({"k": "dec:" + str(e[0]), "x": e[1], "z": e[2], "yaw": e[3], "st": "12345", "os": "777"})
	Game.MW = int(root.get_meta("mw", 80))
	Game.MH = int(root.get_meta("mh", 60))
	var n := Game.MW * Game.MH
	grid.resize(n)
	grid.fill(0)
	room_of.resize(n)
	room_of.fill(-1)
	biome.resize(n)
	biome.fill(dun["bio"])
	rooms.clear()
	for r in root.get_meta("rooms", []):
		rooms.append(r as Rect2i)
	themes.clear()
	for t in root.get_meta("themes", []):
		themes.append(int(t))
	for i in rooms.size():
		var r := rooms[i]
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				if inb(Vector2i(x, y)):
					room_of[idx(Vector2i(x, y))] = i
	var tm := root.get_node_or_null("Pianta") as GridMap
	if tm != null:
		for c3: Vector3i in tm.get_used_cells():
			var c := Vector2i(c3.x, c3.z)
			if inb(c):
				grid[idx(c)] = 1
	var torce := root.get_node_or_null("Torce")
	if torce != null:
		for t in torce.get_children():
			add_torch(Vector2i(floori((t as Node3D).position.x), floori((t as Node3D).position.z)))
	exit_cell = root.get_meta("exit_cell", Vector2i.ZERO)
	boss_kind = str(root.get_meta("boss_kind", ""))
	boss_pos = root.get_meta("boss_pos", Vector2.ZERO)
	boss_tint = root.get_meta("boss_tint", Color.WHITE)
	var ogg := root.get_node_or_null("Oggetti")
	if ogg != null:
		for o in ogg.get_children():
			if not (o is Node3D) or not (o as Node3D).visible:
				continue
			var k := str(o.get_meta("kind", ""))
			var opx := Vector2((o as Node3D).position.x, (o as Node3D).position.z) * Game.TS      # in pixel, come prima
			var c := Vector2i((opx / Game.TS).round())
			var p: Prop = null
			match str(o.get_meta("via", "add_prop")):
				"uscita":
					exit_cell = c
					_uscita_interno(c)
				"decor":
					decor(k, c)
				"loot":
					drop_loot(opx + Vector2(8, 8), o.get_meta("item", loot_tome()))
				"try_place":
					p = try_place(k, c, bool(o.get_meta("fx", false)))
				_:
					if k == "bonfire" and not area.begins_with("int|") and not rooms.is_empty() and rooms[0].has_point(c):
						persist["fires"][key(c)] = true       # il falo' dell'ingresso del dungeon e' gia' scoperto
					p = add_prop(k, c)
			if p != null and o.has_meta("dest"):
				p.dest = str(o.get_meta("dest"))
				if k == "portal":
					Game.make_light(p, Vector2(0, -8), Color(0.7, 0.4, 1.0), 1.6, 0.7)
	if dun.get("safe", false):
		for fe in furn:
			var bp: Prop = fe[0]
			if bp.kind == "bed_top" and not props.has(bp):
				props.append(bp)
	spawns.clear()
	var nem := root.get_node_or_null("Nemici")
	if nem != null and not dun.get("safe", false):
		for e in nem.get_children():
			if not (e is Node3D) or not (e as Node3D).visible:
				continue
			spawns.append({"k": str(e.get_meta("k", "rat")), "pos": Vector2((e as Node3D).position.x, (e as Node3D).position.z) * Game.TS, "mult": float(e.get_meta("mult", 1.0)),
				"elite": bool(e.get_meta("elite", false)), "tint": e.get_meta("tint", Color.WHITE)})
	root.free()
	spawn_all()
	if testing:
		print("AREA dalla scena di Godot: ", a, " oggetti=", props.size(), " nemici=", spawns.size())
	return true


## scrive la scena dell'area appena costruita (se manca). Va fatto con persist pulito (niente rotti, aperti, accesi)
func area_scrivi(a: String, arredi: Array = [], temi: Array = []) -> bool:
	var path := area_file(a)
	if ResourceLoader.exists(path):
		return false
	var root := Node3D.new()
	root.name = "Area"
	root.set_script(load("res://scripts/vista_area.gd"))
	root.set_meta("nota", "Area 3D: Pianta = GridMap (celle dipinte = pavimento, vuote = muro). Torce, Oggetti, Nemici, Arredi3D = Marker3D: x e z in celle, rotazione Y = verso. Oggetti: angolo in alto a sinistra = cella. Non cambiare le meta via e kind. Nemici: meta k, mult, elite, tint. Arredi3D: meta k = dec:tipo. temi = tema 3D di ogni stanza (0 cripta, 1 tesoro, 2 prigione, 3 santuario, 4 magazzino).")
	root.set_meta("mw", Game.MW)
	root.set_meta("mh", Game.MH)
	root.set_meta("rooms", Array(rooms))
	root.set_meta("themes", Array(themes))
	root.set_meta("exit_cell", exit_cell)
	root.set_meta("boss_kind", boss_kind)
	root.set_meta("boss_pos", boss_pos)
	root.set_meta("boss_tint", boss_tint)
	root.set_meta("temi", temi.duplicate())
	var tm := GridMap.new()
	tm.name = "Pianta"
	tm.mesh_library = load(AREE_DIR + "pianta3d.tres") as MeshLibrary
	tm.cell_size = Vector3.ONE
	tm.cell_center_x = false
	tm.cell_center_y = false
	tm.cell_center_z = false
	root.add_child(tm)
	tm.owner = root
	for y in Game.MH:
		for x in Game.MW:
			if grid[idx(Vector2i(x, y))] >= 1:
				tm.set_cell_item(Vector3i(x, 0, y), 0)
	var torce := Node3D.new()
	torce.name = "Torce"
	root.add_child(torce)
	torce.owner = root
	for nd in area_nodes:
		if is_instance_valid(nd) and (nd as Node).has_meta("torcia") and not (nd as Node).is_queued_for_deletion():
			var mk := Marker3D.new()
			mk.name = "Torcia"
			var tc: Vector2 = Vector2(nd.get_meta("torcia")) + Vector2(0.5, 0.5)
			mk.position = Vector3(tc.x, 0, tc.y)
			mk.gizmo_extents = 0.4
			torce.add_child(mk, true)
			mk.owner = root
	var ogg := Node3D.new()
	ogg.name = "Oggetti"
	root.add_child(ogg)
	ogg.owner = root
	var senza := 0
	for p in ents.get_children():
		if not (p is Prop) or (p as Node).is_queued_for_deletion():
			continue
		if not (p as Node).has_meta("via"):
			senza += 1
			print("AREA ", a, ": senza etichetta ", (p as Prop).kind, " ", (p as Prop).cell)
			continue
		var pr := p as Prop
		var sp := Marker3D.new()
		sp.name = pr.kind
		sp.gizmo_extents = 0.4
		var ppx := Vector2(pr.cell) * Game.TS
		if pr.kind == "loot":
			ppx = pr.position + Vector2(0, -16)      # drop_loot: (x - 8, y + 8) -> il punto e' posizione + (8, 8) - (8, -8)
			sp.set_meta("item", pr.item)
		sp.position = Vector3(ppx.x / Game.TS, 0, ppx.y / Game.TS)
		sp.set_meta("via", pr.get_meta("via"))
		sp.set_meta("kind", pr.kind)
		if pr.get_meta("via") == "try_place" and bool(pr.get_meta("fx", false)):
			sp.set_meta("fx", true)
		if pr.dest != "":
			sp.set_meta("dest", pr.dest)
		ogg.add_child(sp, true)
		sp.owner = root
	var nem := Node3D.new()
	nem.name = "Nemici"
	root.add_child(nem)
	nem.owner = root
	for e: Dictionary in spawns:
		var en := Marker3D.new()
		en.gizmo_extents = 0.4
		en.name = str(e["k"])
		var epx: Vector2 = e["pos"]
		en.position = Vector3(epx.x / Game.TS, 0, epx.y / Game.TS)
		en.set_meta("k", str(e["k"]))
		en.set_meta("mult", float(e["mult"]))
		en.set_meta("elite", bool(e["elite"]))
		if e["tint"] != Color.WHITE:
			en.set_meta("tint", e["tint"])
		nem.add_child(en, true)
		en.owner = root
	var ar := Node3D.new()
	ar.name = "Arredi3D"
	root.add_child(ar)
	ar.owner = root
	for g: Array in arredi:
		var mk := Marker3D.new()
		mk.name = str(g[0]).substr(4)
		mk.position = Vector3((g[1] as Vector2).x, 0, (g[1] as Vector2).y)
		mk.rotation.y = float(g[2])
		mk.gizmo_extents = 0.4
		mk.set_meta("k", str(g[0]))
		mk.set_meta("st", str(g[3]))
		mk.set_meta("os", str(g[4]))
		ar.add_child(mk, true)
		mk.owner = root
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(AREE_DIR))
	var ps := PackedScene.new()
	var ok := ps.pack(root) == OK and ResourceSaver.save(ps, ProjectSettings.globalize_path(path)) == OK
	root.free()
	if senza > 0:
		print("AREA ", a, ": oggetti senza etichetta (non salvati)=", senza)
	return ok


# ------------------------------------------------------------------ DUNGEON
func gen_dungeon() -> void:
	carved.clear()
	Game.MW = int(dun.get("mw", 80))
	Game.MH = int(dun.get("mh", 60))
	var n := Game.MW * Game.MH
	grid.resize(n)
	grid.fill(0)
	room_of.resize(n)
	room_of.fill(-1)
	biome.resize(n)
	biome.fill(dun["bio"])
	var tries := 0
	var house_attached: bool = str(dun.get("type", "")) == "house"
	if house_attached:
		# casa: una stanza sola (case piccole) oppure due stanze attaccate, divise da un muro con un passaggio
		var ap := area.split("|")
		var hh := hash(Vector2i(int(ap[2]) if ap.size() > 3 else 0, int(ap[3]) if ap.size() > 3 else 0))
		var two: bool = absi(hh) % 3 != 0
		var rw: Array = dun.get("rw", [7, 10])
		var rh: Array = dun.get("rh", [6, 8])
		var w0 := randi_range(rw[0], rw[1])
		var h0 := randi_range(rh[0], rh[1])
		if not two:
			w0 = randi_range(maxi(6, rw[0] - 1), rw[0] + 1)
			h0 = randi_range(maxi(5, rh[0] - 1), rh[0] + 1)
		var w1 := randi_range(rw[0] - 1, rw[1] - 2)
		var h1 := randi_range(rh[0] - 1, rh[1])
		var total := w0 + (1 + w1 if two else 0)
		var x0 := Game.MW / 2 - total / 2
		rooms.append(Rect2i(x0, Game.MH / 2 - h0 / 2, w0, h0))
		if two:
			rooms.append(Rect2i(x0 + w0 + 1, Game.MH / 2 - h1 / 2, w1, h1))
		tries = 9999
	while rooms.size() < int(dun["rooms"]) and tries < 800:
		tries += 1
		var rw: Array = dun.get("rw", [8, 15])
		var rh: Array = dun.get("rh", [6, 11])
		var w := randi_range(rw[0], rw[1])
		var h := randi_range(rh[0], rh[1])
		var r := Rect2i(randi_range(3, Game.MW - w - 4), randi_range(3, Game.MH - h - 4), w, h)
		var bad := false
		for o in rooms:
			if r.grow(3).intersects(o):
				bad = true
				break
		if not bad:
			rooms.append(r)
	for i in rooms.size():
		var r := rooms[i]
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				grid[idx(Vector2i(x, y))] = 1
				room_of[idx(Vector2i(x, y))] = i
	if house_attached:
		if rooms.size() > 1:
			# passaggio nel muro divisorio, due celle, al centro della parte in comune
			var ra: Rect2i = rooms[0]
			var rb: Rect2i = rooms[1]
			var y0 := maxi(ra.position.y, rb.position.y)
			var y1 := mini(ra.end.y, rb.end.y)
			var dy := (y0 + y1) / 2 - 1
			var wx := ra.end.x
			for q in 2:
				grid[idx(Vector2i(wx, dy + q))] = 1
				carved.append(Vector2i(wx, dy + q))
	else:
		for i in range(1, rooms.size()):
			carve(center(rooms[i - 1]), center(rooms[i]))
			if randf() < 0.3:
				carve(center(rooms[i]), center(rooms[randi() % i]))
	var rows: Array = dun["rows"]
	for i in rooms.size():
		themes.append(rows[randi() % rows.size()])


func carve(a: Vector2i, b: Vector2i) -> void:
	var x := a.x
	var y := a.y
	while x != b.x:
		grid[idx(Vector2i(x, y))] = 1
		grid[idx(Vector2i(x, y + 1))] = 1
		carved.append(Vector2i(x, y))
		carved.append(Vector2i(x, y + 1))
		x += 1 if x < b.x else -1
	while y != b.y:
		grid[idx(Vector2i(x, y))] = 1
		grid[idx(Vector2i(x + 1, y))] = 1
		carved.append(Vector2i(x, y))
		carved.append(Vector2i(x + 1, y))
		y += 1 if y < b.y else -1


## il pavimento e i muri li disegna il motore 3D dal reticolo; qui restano le torce, le cui luci usa anche il 3D
func build_tiles() -> void:
	for y in Game.MH:
		for x in Game.MW:
			var c := Vector2i(x, y)
			if grid[idx(c)] != 1 and is_floor(c + Vector2i(0, 1)) and randf() < 0.13 and not is_floor(c + Vector2i(-1, 0)) and not is_floor(c + Vector2i(1, 0)):
				add_torch(c)


func add_torch(c: Vector2i) -> void:
	var n := Node2D.new()
	n.set_meta("torcia", c)
	n.position = Vector2(c) * Game.TS + Vector2(8, 10)
	Game.make_fire(n, Vector2(0, -4))
	var l := Game.make_light(n, Vector2(0, 12), Color(1.0, 0.62, 0.3), 1.5, 1.0)
	flick.append([l, 1.0, randf() * 10.0])
	n.z_index = -8
	add_child(n)
	area_nodes.append(n)


func populate_dungeon() -> void:
	var start := rooms[0]
	var far := 1
	var fd := 0.0
	for i in range(1, rooms.size()):
		var d := Vector2(center(rooms[i])).distance_to(Vector2(center(start)))
		if d > fd:
			fd = d
			far = i
	themes[far] = Game.T_SANGUE
	boss_kind = dun["boss"]
	boss_tint = dun.get("tint", Color.WHITE)
	var fires := {0: true, far - 1: true}
	for i in range(2, rooms.size()):
		if i % 4 == 2 and i != far:
			fires[i] = true
	var pool: Array = Game.BIO[dun["bio"]]["pool"]
	var tint: Color = Game.BIO[dun["bio"]]["tint"]
	for i in rooms.size():
		var r := rooms[i]
		var inner := r.grow(-1)
		var corners := [inner.position, Vector2i(inner.end.x - 1, inner.position.y),
			Vector2i(inner.position.x, inner.end.y - 1), Vector2i(inner.end.x - 1, inner.end.y - 1)]
		if i == far:
			for c in corners:
				add_prop("brazier", c)
		elif i == 0:
			corner_set("lamp_top", inner, true)
		if fires.has(i) and i != far:
			var fc := center(r) + Vector2i(2, 0)
			if i == 0:
				persist["fires"][key(fc)] = true
			var bp := add_prop("bonfire", fc)
			if bp != null and i == 0 and last_fire.get("area", "") == "world" and not persist["bosses"].has("_x"):
				pass
		if i == 0:
			var ex := add_prop("portal", center(r) + Vector2i(-2, 0))
			if ex != null:
				ex.dest = "world"
				Game.make_light(ex, Vector2(0, -8), Color(0.7, 0.4, 1.0), 1.6, 0.7)
			continue
		if i == far:
			add_prop("altar", center(r) + Vector2i(0, -2))
			boss_pos = cell_pos(center(r))
			continue
		dungeon_room(r, inner)
		if randf() < 0.09:
			for att in 12:
				var cc := Vector2i(inner.position.x + randi() % inner.size.x, inner.position.y if randf() < 0.5 else inner.end.y - 1)
				if is_floor(cc) and not block.has(cc) and not blocks_opening(cc, Vector2i.ONE):
					add_prop("chest", cc)
					break
		var n: int = min(2 + randi() % 3 + i / 4, 8)
		for k in n:
			var cc := rand_cell(inner)
			if cc != Vector2i(-1, -1):
				spawns.append({"k": pool[randi() % pool.size()], "pos": cell_pos(cc),
					"mult": float(dun["mult"]) + i * 0.05, "elite": randf() < 0.08, "tint": tint})
	for ri in range(2, rooms.size()):
		if ri != far and randf() < 0.35:
			var cc := rand_cell(rooms[ri].grow(-1))
			if cc != Vector2i(-1, -1):
				add_champion(cc, float(dun["mult"]) / 1.5)
	spawn_all()


## tema della stanza: lo stesso calcolo della grafica 3D (che aggiunge sarcofagi, altari, scrigni... lungo i muri secondo il tema)
func room_theme(room: Rect2i) -> int:
	var rr := RandomNumberGenerator.new()
	rr.seed = hash(Vector3i(room.position.x, room.position.y, int(world_seed)))
	var t := int(rr.randi() % 5)
	if room.size.x < 7 or room.size.y < 6:
		t = 4
	return t


## una stanza di dungeon ha un tema e un ordine: angoli tutti uguali, oggetti addossati ai muri, mai a caso in mezzo
func dungeon_room(r: Rect2i, inner: Rect2i) -> void:
	var big := r.size.x >= 10 and r.size.y >= 8
	match room_theme(r):
		0:   # cripta
			corner_set("lamp_top", inner, true)
			spread("skullpile", inner, "S", 2)
		1:   # tesoro
			corner_set("lamp_top", inner, true)
		2:   # prigione
			spread("skullpile", inner, "S", 1)
		3:   # santuario
			corner_set("column_top" if big else "lamp_top", inner, true)
		_:   # magazzino: casse e barili raggruppati in due angoli opposti
			var c0 := randi() % 4
			corner_cluster(inner, c0, ["barrel_top", "crate_top", "sack_top"], 3 + randi() % 2)
			corner_cluster(inner, 3 - c0, ["crate_top", "barrel_top", "sack_top"], 3)


func rand_cell(r: Rect2i) -> Vector2i:
	for k in 30:
		var c := Vector2i(randi_range(r.position.x, r.end.x - 1), randi_range(r.position.y, r.end.y - 1))
		if is_floor(c) and not block.has(c) and not has_carpet(c) and c.distance_to(center(rooms[room_of[idx(c)]])) > 1.5:
			return c
	return Vector2i(-1, -1)


# ------------------------------------------------------------------ oggetti ed entita'
func add_prop(k: String, c: Vector2i) -> Prop:
	if not is_floor(c) or block.has(c) or has_carpet(c) or in_barn(c):      # dentro il fienile non si arriva
		return null
	var ky := key(c)
	if persist["broken"].has(ky):
		return null
	var p := Prop.new()
	p.setup(k, c)
	if k == "elder":
		p.spr.texture = Game.tex("necro")
	block[c] = true
	if k == "candelabra" or k == "brazier":
		var big := k == "brazier"
		Game.make_fire(p, Vector2(0, -16) if not big else Vector2(0, -9), big)
		var l := Game.make_light(p, Vector2(0, -10), Color(1.0, 0.3, 0.2) if big else Color(1.0, 0.68, 0.35),
			2.0 if big else 1.6, 1.1)
		flick.append([l, 1.1, randf() * 10.0])
	if k == "bonfire":
		var cs := "bedroll"
		if area == "world":
			cs = "hut_camp" if biome[idx(c)] in [2, 3, 5] else "tent_camp"
		p.spr.texture = Game.tex(cs)
		p.spr.offset = Vector2(0, -9)
		p.light = Game.make_light(p, Vector2(0, -8), Color(0.45, 0.5, 1.0), 0.8, 0.5)
	if k == "key" and persist["opened"].has("key:sigilli"):
		return null
	if k == "shrine" and persist["opened"].has(ky):
		p.opened = true
		p.spr.modulate = Color(0.5, 0.5, 0.6)
	if k == "lever" and persist["opened"].has("lever:sanat"):
		p.spr.modulate = Color(0.6, 0.6, 0.7)
		p.spr.flip_h = true
	if k == "chest" and persist["opened"].has(ky):
		p.opened = true
		p.spr.modulate = Color(0.5, 0.45, 0.55)
	ents.add_child(p)
	props.append(p)
	p.set_meta("via", "add_prop")
	if k == "bonfire" and persist["fires"].has(ky):
		light_bonfire(p)
	return p


func light_bonfire(p: Prop) -> void:
	if p.lit:
		return
	p.lit = true
	persist["fires"][key(p.cell)] = true
	if p.light != null:
		p.light.energy = 1.15
		p.light.texture_scale = 1.9
		p.light.color = Color(1.0, 0.8, 0.5)
		flick.append([p.light, 1.15, randf() * 10.0])


func spawn_enemy(k: String, pos: Vector2, mult := 1.0, elite := false, tint := Color.WHITE) -> Enemy:
	var e := Enemy.new()
	e.setup(self, k, mult, elite, tint)
	e.position = pos
	ents.add_child(e)
	enemies.append(e)
	return e


func spawn_projectile(pos: Vector2, dir: Vector2, spd: float, d: float, slow := 0.0, style := "fire") -> void:
	var p := Projectile.new()
	p.setup(self, dir, spd, d, slow, style)
	p.position = pos
	fx.add_child(p)


func drop(pos: Vector2, k: String, v: int) -> void:
	var p := Pickup.new()
	p.setup(self, k, v)
	p.position = pos
	ents.add_child(p)
	pickups.append(p)


func make_stain() -> void:
	if stain_data.is_empty() and persist.has("macchia"):      # partita ricaricata: la macchia e' ancora li'
		var mc: Dictionary = persist["macchia"]
		stain_data = {"area": str(mc["area"]), "pos": Vector2(float(mc["x"]), float(mc["y"])), "souls": int(mc["souls"]), "relics": mc.get("relics", {})}
	if stain_data.is_empty() or stain_data["area"] != area:
		return
	stain = Node2D.new()
	stain.position = stain_data["pos"]
	var s := Sprite2D.new()
	s.texture = Game.tex("soul")
	s.scale = Vector2(2, 2)
	s.offset = Vector2(0, -6)
	stain.add_child(s)
	Game.make_light(stain, Vector2(0, -6), Color(0.3, 1.0, 0.7), 1.2, 1.0)
	ents.add_child(stain)


func build_ui() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 2
	add_child(cl)
	var vg := ColorRect.new()
	vg.set_anchors_preset(Control.PRESET_FULL_RECT)
	vg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nvoid fragment(){vec2 uv=UV-0.5;float v=smoothstep(0.36,0.85,length(uv*vec2(1.0,0.85)));COLOR=vec4(0.03,0.0,0.07,v*0.5);}"
	var mat := ShaderMaterial.new()
	mat.shader = sh
	vg.material = mat
	cl.add_child(vg)
	hud = Hud.new()
	hud.main = self
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(hud)
	# comandi touch: solo su telefoni/tablet (o con --touch per provarli sul PC)
	if DisplayServer.is_touchscreen_available() or OS.has_feature("mobile") or OS.get_cmdline_user_args().has("--touch"):
		# telefono piu' largo del 16:9: la finestra si allarga e i comandi vanno nelle bande laterali
		get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		var tl := CanvasLayer.new()
		tl.layer = 9
		add_child(tl)
		var tc := TouchControls.new()
		tc.main = self
		tl.add_child(tc)
	var fl := CanvasLayer.new()
	fl.layer = 10
	add_child(fl)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fl.add_child(fade)


# ------------------------------------------------------------------ fisica
func solid(c: Vector2i) -> bool:
	return not is_floor(c) or block.has(c)


func solid_at(p: Vector2) -> bool:
	if skin != null and is_instance_valid(skin) and skin.world_on:
		return not skin.world_free(p, 3.0)
	return solid(Vector2i(floori(p.x / Game.TS), floori(p.y / Game.TS)))


func free_at(p: Vector2, r: float) -> bool:
	if side_scroll_active:
		return skin is W3DSkin and (skin as W3DSkin).world_free(p, r)
	if skin != null and is_instance_valid(skin) and skin.world_on:
		return skin.world_free(p, r)
	return not (solid_at(p + Vector2(-r, -r + 3)) or solid_at(p + Vector2(r, -r + 3))
		or solid_at(p + Vector2(-r, r)) or solid_at(p + Vector2(r, r)))


func move_body(o: Node2D, d: Vector2, r: float) -> void:
	if side_scroll_active and side_road == null:      # la radura temporale: si resta dentro il suo riquadro
		var bounds_min := Vector2(side_scroll_start_x + r, side_scroll_start_y + r)
		var bounds_max := Vector2(side_scroll_goal_x - r, side_scroll_goal_y - r)
		var target_position := (o.position + d).clamp(bounds_min, bounds_max)
		var travel_vector := target_position - o.position
		var steps := maxi(1, ceili(travel_vector.length() / maxf(r * 0.6, 4.0)))
		for i in steps:
			var next_position := o.position + travel_vector / float(steps)
			if not (skin as W3DSkin).world_free(next_position, r):
				break
			o.position = next_position
		return
	if free_at(o.position + Vector2(d.x, 0), r):
		o.position.x += d.x
	if free_at(o.position + Vector2(0, d.y), r):
		o.position.y += d.y


## movimento dei mezzi evocati nel mondo aperto: l'ufo vola sopra tutto, il carrarmato abbatte gli ostacoli
func move_vehicle(o: Node2D, d: Vector2, r: float, kind: String) -> void:
	if area == "world":
		if kind == "ufo":
			var lim := Vector2(Game.MW, Game.MH) * Game.TS - Vector2(10, 10)
			o.position = (o.position + d).clamp(Vector2(10, 10), lim)
			return
		if kind == "tank" and d.length_squared() > 0.0:
			var ahead := o.position + d.normalized() * (r + 5.0)
			var probes: Array = [ahead, ahead + d.normalized().orthogonal() * (r + 3.0), ahead - d.normalized().orthogonal() * (r + 3.0),
				o.position + Vector2(d.x, 0) + Vector2(sign(d.x) * (r + 3.0), 0), o.position + Vector2(0, d.y) + Vector2(0, sign(d.y) * (r + 3.0))]
			for pp in probes:
				_tank_crush(Vector2i(floori(pp.x / Game.TS), floori(pp.y / Game.TS)))
	move_body(o, d, r)


func _tank_crush(c: Vector2i) -> void:
	if not inb(c):
		return
	if dest_cells.has(c) and is_instance_valid(dest_cells[c]):
		var pr: Prop = dest_cells[c]
		destroy_at(c, pr, pr.dm, pr.dd, false)
	elif terrain_breakable(c) and solid(c):
		var ti := Destruct.terrain(biome[idx(c)])
		destroy_at(c, null, str(ti["m"]), str(ti["d"]), false)   # anche montagne e muri, ma senza bottino


## il mezzo e' finito sopra un ostacolo (l'ufo vola): rimetti il personaggio sul terreno libero piu' vicino
func unstick(o: Node2D, r: float) -> void:
	if free_at(o.position, r):
		return
	for ring in range(1, 14):
		for i in 16:
			var p: Vector2 = o.position + Vector2.from_angle(i * TAU / 16.0) * (ring * 8.0)
			if free_at(p, r):
				o.position = p
				return


# ------------------------------------------------------------------ eventi di gioco
func say(s: String) -> void:
	msg = s
	msg_t = 3.0


func shake(v: float) -> void:
	if not bool(settings["shake"]):
		return
	shake_v = max(shake_v, v)


func hitstop(s: float) -> void:
	if player != null and player.boost:
		return      # power up: si colpisce di continuo, i micro-rallentatori diventavano uno scatto continuo
	hitstop_t = max(hitstop_t, s * 0.5)


func popup(pos: Vector2, s: String, c: Color) -> void:
	if has_meta("niente_scritte"):      # riprese del trailer
		return
	var l := Label.new()
	l.text = Loc.t(s)
	l.text = l.text.to_upper()
	l.add_theme_font_override("font", Game.font())
	l.add_theme_font_size_override("font_size", 9)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_shadow_color", Color(0.02, 0, 0.05))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.add_theme_constant_override("shadow_outline_size", 1)
	l.position = pos - Vector2(8, 4)
	fx.add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position:y", l.position.y - 14.0, 0.6)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.6)
	tw.tween_callback(l.queue_free)


var burst_pool := {8: [], 20: [], 48: []}


func burst(pos: Vector2, c: Color, n: int, speed: float, life: float) -> void:
	if skin != null and is_instance_valid(skin):
		skin.burst3d(pos, c, n, speed, life)
		return
	var cls := 8 if n <= 8 else (20 if n <= 20 else 48)
	var pool: Array = burst_pool[cls]
	var p: CPUParticles2D = null
	for q in pool:
		if is_instance_valid(q) and not q.emitting:
			p = q
			break
	if p == null:
		if pool.size() >= 14:
			return
		p = CPUParticles2D.new()
		p.amount = cls
		p.one_shot = true
		p.explosiveness = 1.0
		p.spread = 180.0
		p.gravity = Vector2.ZERO
		p.scale_amount_min = 1.2
		p.scale_amount_max = 2.4
		p.damping_min = 40.0
		p.damping_max = 80.0
		p.emitting = false
		fx.add_child(p)
		pool.append(p)
	p.position = pos + Vector2(0, -4)
	p.lifetime = life
	p.initial_velocity_min = speed * 0.3
	p.initial_velocity_max = speed
	p.color = c
	p.restart()
	p.emitting = true


## proiettili e magie: rompono gli oggetti leggeri (barili, casse, fieno...) entro il raggio r, come un colpo di qualsiasi arma
func light_break(pos: Vector2, r: float, max_n := 1) -> bool:
	var any := false
	for i in max_n:
		var got := false
		for p in props.duplicate():
			if is_instance_valid(p) and p.breakable and p.position.distance_to(pos) < r + 8.0:
				break_prop(p)
				got = true
				break
		if not got and skin is W3DSkin:
			got = (skin as W3DSkin).hit_world_prop(pos, Vector2.RIGHT, r, 4.0, 1.0, "sword", false) if area == "world" else StanzaViva.colpo(skin, pos, Vector2.RIGHT, r, 4.0, 1.0, "sword", false)
		if not got:
			break
		any = true
	return any


## le salite rallentano e le discese accelerano un poco (pendenza in quota per cella lungo la direzione di marcia)
func slope_speed(pos: Vector2, dir: Vector2) -> float:
	if area != "world" or dir.length() < 0.1 or not (skin is W3DSkin):
		return 1.0
	var sk := skin as W3DSkin
	var d := dir.normalized() * 12.0
	var g := sk.elev_at((pos.x + d.x) / 16.0, (pos.y + d.y) / 16.0) - sk.elev_at(pos.x / 16.0, pos.y / 16.0)
	return clampf(1.0 - g / 12.0 * 16.0 * 0.5, 0.6, 1.2)


func break_prop(p: Prop) -> void:
	props.erase(p)
	block.erase(p.cell)
	persist["broken"][key(p.cell)] = true
	var a_pezzi := StanzaViva.prop_rotto(self, p)
	burst(p.position, Color(0.45, 0.28, 0.18).darkened(0.5 if a_pezzi else 0.0), 6 if a_pezzi else 12, 55.0, 0.5)
	drop(p.position, "soul", randi_range(3, 8))
	p.queue_free()


func enemy_died(e: Enemy) -> void:
	enemies.erase(e)
	Campaign.on_enemy_died(e)
	if side_scroll_active:
		side_scroll_enemies.erase(e)
		burst(e.position, Color(0.9, 0.85, 0.75), 12, 55.0, 0.4)
		snd("kill")
		e.queue_free()
		return
	Necro.on_enemy_died(self, e)
	CastelMalora.caduto(self, e)
	beast_note(e.kind, true)
	if not (e.is_boss and e.kind == "vampire"):
		mat_drops(str(e.kind), e.champ)
	BarnMission.on_kill(self, e)
	if not e.sref.is_empty():
		Story.on_kill(self, e.sref)
		Taglie.riscossa(self, e)
		e.sref["alive"] = false
		e.sref["node"] = null
	quest_event("kill", e.kind, e.champ)
	e.death_trait()
	if e.kind == "ooze" and not e.is_boss:
		for i in 2:
			var sp := spawn_enemy("ooze_small", e.position + Vector2(randf_range(-9, 9), randf_range(-6, 6)), 1.0, false, Color.WHITE)
			sp.horde = e.horde
			sp.awake = true
			sp.set_process(true)
	player.kills += 1
	chrono_gain(60.0 if e.is_boss else (18.0 if e.champ else 8.0))
	snd2("morte_" + str(e.kind), "morte_default")        # audio/sfx/morte_<tipo>.ogg (es. morte_goblin) sostituisce il suono generico "kill"
	burst(e.position, Color(0.9, 0.85, 0.75), 18 if not e.is_boss else 70, 70.0, 0.6)
	burst(e.position, Color(0.7, 0.1, 0.2), 12, 50.0, 0.7)
	shake(10.0 if e.is_boss else 3.0)
	hitstop(0.12 if e.is_boss else 0.04)
	chain += 1
	chain_t = 5.5
	if chain == 5 or chain == 10 or chain == 20:
		say("SERIE x%d!" % chain)
		burst(player.position, Color(1.0, 0.75, 0.3), 24, 60.0, 0.6)
		snd("level")
	var fl := 1.0 if (run_mode or e.is_boss) else e.fattore_livello(player.lv)
	var gain0 := int(round(e.xp * e.souls_mult * fl * (1.0 + 0.1 * player.r("fortuna") + 0.02 * player.a("fort") + 0.06 * player.rl("moneta")) * chain_mult() * (2.0 if player.zmode == 1 else 1.0)))
	if e.horde and Story.barn_assault_active(self):
		gain0 = Story.barn_horde_soul_reward(gain0)
	run_souls_total += gain0
	if gain0 > 0:
		drop(e.position, "soul", gain0)
	if true:
		if e.is_boss:
			drop_shard(e.position, e.kind)
		elif e.champ and randf() < 0.4:
			drop_shard(e.position, e.kind)
		elif e.elite and randf() < 0.08 and Spirit.DATA.has(e.kind):
			drop_shard(e.position, e.kind)
	player.mana = min(player.max_mana, player.mana + 2.5)
	player.focus = minf(100.0, player.focus + (3.0 if player.zmode > 0 else 0.5))
	if e.is_boss:
		maybe_drop(e.position, 1.0, [0, 0, 65, 35], 0.5)
		drop_relic(e.position)
	elif e.champ:
		maybe_drop(e.position, 0.2, [25, 50, 20, 5], 0.12)
		if randf() < 0.12:
			drop_relic(e.position)
	elif randf() < 0.012:
		maybe_drop(e.position, 1.0, [80, 17, 3, 0], 0.0)
	if not e.is_boss and not e.champ and not e.horde and randf() < 0.004:
		drop_relic(e.position)
	if player.rl("cenere") > 0 and randf() < 0.08 * player.rl("cenere"):
		burst(e.position, Color(0.95, 0.5, 0.2), 26, 80.0, 0.5)
		snd("slam")
		for en in enemies.duplicate():
			if en != e and en.position.distance_squared_to(e.position) < 2000.0:
				en.hurt(player.dmg() * 0.7, (en.position - e.position).normalized(), 90.0, false)
	if e.champ:
		burst(e.position, Color(1.0, 0.7, 0.3), 30, 70.0, 0.7)
		if randf() < 0.25:
			grant_graces(1, "BOTTINO: " + e.nm)
	player.hp = min(player.max_hp, player.hp + 0.4 + 2.0 * player.r("sangue") + 0.8 * player.rl("nodo"))
	if e.is_boss:
		PlayLog.note(self, "custode_sconfitto", e.kind)
		persist["bosses"][e.kind] = true
		save_game()
		if run_mode:
			run_boss_alive = false
			run_stage += 1
			run_souls_total += 500
			player.hp = player.max_hp
			drop_relic(e.position)
			drop_relic(e.position)
			if e.kind == "vampire":
				end_run(true)
			else:
				say("CUSTODE SCONFITTO: LA VALLE TREMA")
		if e.kind == "vampire" and not run_mode:
			if not FinaliCine.parti(self):      # i tre finali: decide il debito
				state = "win"
				over_t = 2.0
		elif e.kind in ["boss_wraith", "boss_gargoyle", "boss_forge"]:
			guardians += 1
			say("CUSTODE SCONFITTO  %d / 3" % guardians)
			if guardians >= 3:
				say("I TRE SIGILLI SI SPEZZANO: LA CRIPTA E' APERTA")
		else:
			grant_graces(2, "TROFEO: " + e.nm)
			for i in 6:
				drop(e.position, "soul", randi_range(60, 110))
	e.queue_free()


## modalita' debug (menu F2, gruppo STORIA E OROLOGIO): non si muore; il tempo di gioco puo' scorrere a x4
var debug_god := false
var debug_speed := 1.0


func game_over(_win: bool) -> void:
	if state == "dying":
		return
	if debug_god and not _win and player != null:
		player.hp = player.max_hp      # modalita' debug: non si muore
		return
	if not _win and side_road == null and not side_scroll_active and ufo == null and Rewind.use(self):
		return      # il riavvolgimento (premio del Falciatore) lo rimette in piedi qualche secondo prima
	if not _win and ForgeColpo.ricomincia(self):
		return      # contro l'Esattore si ricomincia lo scontro, non le Forge
	if not _win and side_road == null and not side_scroll_active and ufo == null and not run_mode and MinutoOttavia.chiede(self):
		return      # il minuto di Castel Malora: si sceglie se spenderlo
	if side_road != null:
		side_road.play.die()
		return
	if side_scroll_active:
		if _side_scroll_reset_temporal_clearing_after_death():
			say("TORNA ALLA RADURA DOPO IL RISVEGLIO PER RIPROVARE")
		else:
			state = "play"
			_side_scroll_stop()
			_mission_test_restore()
			say("TEST SIDE SCROLLING INTERROTTO")
			return
	PlayLog.note(self, "morte", area)
	state = "dying"
	death_area = area
	death_pos = player.position
	arena_cancel()
	player.set_zmode(0)
	snd("death")
	death_t = 2.6
	player.spr.visible = false
	burst(player.position, Color(0.7, 0.05, 0.12), 40, 70.0, 0.9)
	shake(8.0)
	if stain != null:
		stain.queue_free()
		stain = null
	stain_data = {}
	if player.souls > 0 or player.relics.size() > 0:
		stain_data = {"area": area, "pos": player.position, "souls": player.souls, "relics": player.relics.duplicate()}
		make_stain()
		persist["macchia"] = {"area": area, "x": player.position.x, "y": player.position.y, "souls": player.souls, "relics": player.relics.duplicate()}
	else:
		persist.erase("macchia")
	player.souls = 0
	player.relics = {}


## salta il dungeon iniziale: il carceriere conta come sconfitto e si esce nel mondo
func skip_d0() -> void:
	persist["bosses"]["boss_jailer"] = true
	for e in enemies:
		if is_instance_valid(e):
			e.queue_free()
	enemies.clear()
	change_area("world")


var respawn_fix := 0.0


## primo punto libero attorno a p (anche dai solidi del mondo 3D): niente respawn incastrati
func safe_spot(p: Vector2) -> Vector2:
	for ring in range(0, 21):
		for a in (1 if ring == 0 else 16):
			var q := p + Vector2.from_angle(TAU * a / 16.0) * (ring * 8.0)
			if free_at(q, 5.0):
				return q
	return p


## dopo il respawn, quando il terreno attorno e' carico, se si e' incastrati si viene spostati
func respawn_fix_update(dt: float) -> void:
	if respawn_fix <= 0.0:
		return
	respawn_fix -= dt
	if respawn_fix <= 0.0 and not free_at(player.position, 5.0):
		player.position = safe_spot(player.position)


func respawn() -> void:
	# finche' il villaggio e' invaso non ci sono accampamenti: ci si rialza dove si e' caduti, o all'uscita della
	# prigione (chi muore nelle celle resta nelle celle). Mai in paese se non si e' morti li'.
	if not run_mode and death_area != "d0" and persist["bosses"].has("boss_jailer") and not Story.village_free(self):
		_respawn_in_the_field()
		return
	# le celle non hanno falo': chi muore li' si risveglia dove la partita e' cominciata
	var in_cells := not run_mode and death_area == "d0"
	var lf_area: String = "d0" if in_cells else str(last_fire["area"])
	if lf_area != area:
		build_area(lf_area)
	state = "play"
	player.apply_stats()
	player.hp = player.max_hp
	player.st = player.max_st
	player.flasks = player.max_flasks
	player.inv = 1.2
	player.kb = Vector2.ZERO
	player.atk_t = 0.0
	player.heavy_t = 0.0
	player.dash_t = 0.0
	player.drink_t = 0.0
	player.spr.visible = true
	if in_cells:
		last_fire = prison_start()
	ensure_area(cell_pos(last_fire["cell"]), 2)
	player.position = safe_spot(cell_pos(last_fire["cell"]) + Vector2(0, 18))
	respawn_fix = 2.0
	player.cam.reset_smoothing()
	spawn_all()
	if in_cells:
		say("TI RISVEGLI NELLA TUA CELLA")
		return
	say("TI SVEGLI ALL'ACCAMPAMENTO" if stain_data.get("relics", {}).size() == 0 else "TI SVEGLI ALL'ACCAMPAMENTO: LE RELIQUIE SONO NELLA MACCHIA")


## il punto in cui comincia la partita, nelle celle (serve la prigione caricata)
func prison_start() -> Dictionary:
	var at := Vector2(center(rooms[0])) * Game.TS + Vector2(8, 36)
	return {"area": "d0", "cell": Vector2i(((at - Vector2(0, 18)) / Game.TS).floor())}


const BACK_MIN := 10                 # celle fra la macchia e il punto in cui ci si rialza
const BACK_MAX := 14
const SAFE_AROUND := 8.0 * 16.0      # solo chi e' addosso al punto di risveglio si ritira
const SAME_SPOT := 12.0 * 16.0       # due morti cosi' vicine e ravvicinate: si riparte dalla prigione
const SAME_SPOT_TIME := 60.0
var field_death_pos := Vector2(-1e9, -1e9)
var field_death_t := -1e9


## a qualche passo da dove si e' caduti, in un punto da cui ci si puo' tornare a piedi, il piu' lontano possibile
## dai mostri: la macchia va ripresa, e chi la sorveglia e' ancora li'. Senza posto adatto si resta dove si e' caduti.
func back_from(fell: Vector2) -> Vector2:
	var start := Vector2i((fell / 16.0).floor())
	if not free_at(cell_pos(start), 5.0):
		start = Vector2i((safe_spot(fell) / 16.0).floor())
	var steps := {start: 0}
	var queue: Array = [start]
	var best := fell
	var best_score := -INF
	var head := 0
	while head < queue.size():
		var c: Vector2i = queue[head]
		head += 1
		var away := Vector2(c - start).length()
		if away >= BACK_MIN and away <= BACK_MAX:
			var nearest := 400.0
			for e in enemies:
				if is_instance_valid(e) and not e.dying:
					nearest = minf(nearest, e.position.distance_to(cell_pos(c)))
			# a parita' di sicurezza, il cammino di ritorno piu' breve
			var score := nearest - float(steps[c])
			if score > best_score:
				best_score = score
				best = cell_pos(c)
		if away >= BACK_MAX:
			continue
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var q: Vector2i = c + d
			if not steps.has(q) and inb(q) and free_at(cell_pos(q), 5.0):
				steps[q] = int(steps[c]) + 1
				queue.append(q)
	return best


## il punto davanti all'uscita della prigione
func prison_exit_pos() -> Vector2:
	return cell_pos((ENTR["d0"] as Vector2i) + Vector2i(0, 2))


func _respawn_in_the_field() -> void:
	var played := float(persist.get("play_t", 0.0))
	var where := death_pos
	var trapped := death_pos.distance_to(field_death_pos) < SAME_SPOT and played - field_death_t < SAME_SPOT_TIME
	var at_prison := death_area != "world" or trapped
	field_death_pos = death_pos
	field_death_t = played
	if area != "world":
		build_area("world")
	if at_prison:
		where = prison_exit_pos()
		field_death_pos = Vector2(-1e9, -1e9)
	state = "play"
	player.apply_stats()
	player.hp = player.max_hp
	player.st = player.max_st
	player.flasks = player.max_flasks
	player.inv = 4.0
	player.kb = Vector2.ZERO
	player.atk_t = 0.0
	player.heavy_t = 0.0
	player.dash_t = 0.0
	player.drink_t = 0.0
	player.spr.visible = true
	player.position = where
	ensure_area(where, 2)
	if not at_prison and skin is W3DSkin:
		(skin as W3DSkin)._stream(false)      # i muri attorno devono esserci per cercare la via del ritorno
	player.position = safe_spot(where) if at_prison else back_from(where)
	respawn_fix = 2.0
	player.cam.reset_smoothing()
	spawn_all()
	# ci si rialza senza essere gia' circondati, ma chi sorveglia la macchia resta fra noi e le anime perse
	for e in enemies:
		if is_instance_valid(e) and not e.dying and e.position.distance_to(player.position) < SAFE_AROUND:
			var out: Vector2 = e.position - player.position
			e.position = safe_spot(player.position + (out.normalized() if out.length() > 1.0 else Vector2.RIGHT) * SAFE_AROUND)
			e.awake = false
			e.set_process(false)
	say("TI RIALZI ALL'USCITA DELLA PRIGIONE" if at_prison else "TI RIALZI A QUALCHE PASSO DA DOVE SEI CADUTO")


func sleep_skip() -> void:
	if day_light() < 0.5:
		day_t = 0.27
	else:
		day_t = fposmod(day_t + 0.25, 1.0)
	set_weather("")
	weather_t = randf_range(60.0, 120.0)
	# durante lo schermo nero gli abitanti tornano ai loro posti (niente folla che esce tutta dalla stessa porta accanto al giocatore)
	PaeseVivo.riassesta(self)


## falo', letti e accampamenti servono solo dopo la liberazione del villaggio
func camps_locked() -> bool:
	return not run_mode and not Story.village_free(self)


func rest(p: Prop) -> void:
	if Story.blocks_fire(self, p):
		say("IL FALO' E' SPENTO: I MOSTRI HANNO INVASO IL VILLAGGIO")
		snd("hurt")
		return
	if camps_locked():
		say("NON PUOI ACCAMPARTI FINCHE' IL VILLAGGIO E' INVASO")
		snd("hurt")
		return
	if p.kind == "bonfire":
		light_bonfire(p)
	last_fire = {"area": area, "cell": p.cell}
	player.apply_stats()
	player.hp = player.max_hp
	player.st = player.max_st
	player.flasks = player.max_flasks
	if not run_mode:
		spawn_all()
	burst(p.position, Color(1, 0.8, 0.5), 14, 40.0, 0.7)
	snd("bonfire")
	state = "fade"
	var message := W3DDream.pending(self)
	var tws := create_tween()
	tws.tween_property(fade, "color:a", 1.0, 0.7)
	tws.tween_callback(sleep_skip)
	if message > 0:      # nel sonno arriva una trasmissione, poi ci si sveglia
		tws.tween_callback(_dream_start.bind(message))
	else:
		_wake(tws)
	save_game()


func _wake(tw: Tween) -> void:
	tw.tween_property(fade, "color:a", 0.0, 0.9)
	tw.tween_callback(func():
		state = "menu"
		say("HAI DORMITO: ORE %s" % day_clock()))


## il messaggio nel sonno n; se qui non si puo' mostrare resta per il prossimo riposo
func _dream_start(n: int) -> void:
	var done := func():
		persist[W3DDream.SEEN] = maxi(int(persist.get(W3DDream.SEEN, 0)), n)
		persist[W3DDream.SEEN_AT] = float(persist.get("play_t", 0.0))
		PlayLog.note(self, "sogno", str(n))
		save_game()
		fade.color.a = 1.0
		state = "fade"
		_wake(create_tween())
	state = "play"
	# chi arriva all'ultima discesa con degli arretrati vede la ripresa intera
	var whole := W3DDream.awaited(self) and W3DDream.seen(self) < n - 1
	if LoggiaCine.play(self, n, done, whole) != null:
		fade.color.a = 0.0      # il velo del sonno starebbe sopra la ripresa
	else:
		state = "fade"
		_wake(create_tween())


## prove: rivede un messaggio senza cambiare la partita
func try_level_up() -> void:
	if run_mode:
		say("SI SALE DI LIVELLO RACCOGLIENDO ISTANTI")
		return
	var c := Upgrades.cost(player.lv)
	if player.souls < c:
		say("ISTANTI INSUFFICIENTI")
		return
	picks = Stats.options(player.attr)
	if picks.is_empty():
		say("HAI RAGGIUNTO LA VETTA")
		return
	pick_sel = 0
	state = "pick"


func choose(i: int) -> void:
	if i >= picks.size():
		return
	if run_mode:
		run_apply_pick(picks[i])
		picks = []
		state = "play"
		snd("page")
		return
	var u: Dictionary = picks[i]
	player.souls -= Upgrades.cost(player.lv)
	var grado_prima := player.stier()
	var slot_prima := player.slot_count()
	player.lv += 1
	PlayLog.note(self, "livello", str(player.lv))
	Consigli.fatto(self, "livello")
	player.ensure_slot3()
	if player.slot_count() > slot_prima:
		say("NUOVA CASELLA DI MAGIA: PREMI 3")
	elif player.stier() > grado_prima:
		say("LE MAGIE SI FANNO PIU' POTENTI: GRADO %d" % player.stier())
	player.attr[u["id"]] = player.a(u["id"]) + 1
	player.apply_stats()
	player.hp = player.max_hp
	player.st = player.max_st
	player.flasks = player.max_flasks
	state = "menu"
	snd("level")
	picks = []
	save_game()
	if player.souls >= Upgrades.cost(player.lv):
		var keep := pick_sel
		try_level_up()
		pick_sel = clampi(keep, 0, maxi(0, picks.size() - 1))


func grant_grace() -> void:
	var l := Upgrades.roll(player.rk)
	if l.is_empty():
		drop(player.position, "soul", 500)
		return
	var u: Dictionary = l[0]
	player.rk[u["id"]] = player.r(u["id"]) + 1
	player.apply_stats()
	say("GRAZIA: %s  (%s)" % [u["n"], u["d"]])


func grant_graces(n: int, title: String) -> void:
	var names: Array = []
	for i in n:
		var l := Upgrades.roll(player.rk)
		if l.is_empty():
			drop(player.position, "soul", 500)
			continue
		var u: Dictionary = l[0]
		player.rk[u["id"]] = player.r(u["id"]) + 1
		names.append(u["n"])
	player.apply_stats()
	say(title + "  +  " + ", ".join(names))


func spawn_parrow(pos: Vector2, dir: Vector2, spd: float, d: float, lf: float, pr: int, col: Color, w: Dictionary, aoe: float, magic: bool, own := false) -> void:
	var a := PArrow.new()
	a.setup(self, dir, spd, d, lf, pr, col, w, aoe, magic)
	a.position = pos
	if own and skin is W3DSkin and (skin as W3DSkin).fpv:      # in prima persona i colpi escono dall'arma e vanno al mirino
		var sk3 := skin as W3DSkin
		var look := Vector2(-sin(sk3.fpv_yaw), -cos(sk3.fpv_yaw))
		a.aim3d(sk3, sk3.fp_muzzle(), sk3.fp_aim_point(), look.angle_to(dir))
	fx.add_child(a)


func add_bolt(a: Vector2, b: Vector2) -> void:
	VillageMind.disastro(b, 90.0)
	if skin is W3DSkin and (skin as W3DSkin).active:
		(skin as W3DSkin).bolt_fx(a, b)
		burst(b, Color(0.8, 0.9, 1.0), 8, 40.0, 0.3)
		return
	var l := Line2D.new()
	l.width = 2.0
	l.default_color = Color(0.8, 0.9, 1.0)
	var pts := PackedVector2Array()
	pts.append(a)
	for i in range(1, 5):
		pts.append(a.lerp(b, i / 5.0) + Vector2(randf_range(-5, 5), randf_range(-5, 5)))
	pts.append(b)
	l.points = pts
	fx.add_child(l)
	burst(b, Color(0.8, 0.9, 1.0), 8, 40.0, 0.3)
	var tw := create_tween()
	tw.tween_property(l, "modulate:a", 0.0, 0.22)
	tw.tween_callback(l.queue_free)


func drop_loot(pos: Vector2, item: Dictionary) -> void:
	if item.is_empty():
		return
	var icon: String = "w_tome"
	if item["k"] == "relic":
		icon = "relic_" + str(item["id"])
	elif item["k"] == "shard":
		icon = "soul"
	elif item["k"] == "a":
		icon = "ai_" + str(item["a"]["slot"])
	elif item["k"] != "tome":
		icon = Rpg.wicon(item)
	var p := Prop.new()
	var cc := Vector2i(floori(pos.x / Game.TS), floori(pos.y / Game.TS))
	p.setup_top(icon, cc, Vector2i(1, 1))
	p.position = Vector2(pos.x - 8.0, pos.y + 8.0)
	p.kind = "loot"
	p.item = item
	p.set_meta("via", "loot")
	var col := Color(0.7, 0.4, 1.0)
	if item["k"] == "w":
		col = Rpg.RARITY[int(item["r"])]["c"]
	elif item["k"] == "relic":
		col = Color(1.0, 0.75, 0.35)
	elif item["k"] == "shard":
		col = Color(0.5, 0.95, 1.0)
		p.spr.scale = Vector2(1.7, 1.7)
		p.spr.modulate = Color(0.7, 1.0, 1.4)
	if item["k"] == "tome" or item["k"] == "relic" or item["k"] == "shard" or int(item.get("r", 0)) >= 1:
		Game.make_light(p, Vector2(8, -8), col, 0.9, 0.8)
	ents.add_child(p)
	props.append(p)


func drop_relic(pos: Vector2) -> void:
	drop_loot(pos + Vector2(randf_range(-8, 8), randf_range(2, 10)), {"k": "relic", "id": Relics.roll()})


func loot_tome() -> Dictionary:
	var pool: Array = []
	for s in Rpg.SPELLS.keys():
		if not player.known.has(s):
			pool.append(s)
	if pool.is_empty():
		return {}
	return {"k": "tome", "s": pool[randi() % pool.size()]}


## contenuto di uno scrigno: di solito anime e materiali; armi, reliquie e tomi sono rari
func chest_loot(p: Prop) -> void:
	var tier := 0
	if area == "world":
		tier = int(Game.BIO[biome_at(int(p.position.x / Game.TS), int(p.position.y / Game.TS))]["tier"])
	elif not dun.is_empty():
		tier = int(Game.BIO[int(dun.get("bio", 1))]["tier"])
	var gold: bool = p.rare
	var got: Array = []
	# anime (la moneta del gioco)
	var souls := int(randi_range(150, 300) if gold else randi_range(40, 90)) * (1.0 + 0.5 * tier)
	var parts := 5 if gold else 3
	for i in parts:
		drop(p.position + Vector2(randf_range(-6, 6), randf_range(2, 8)), "soul", maxi(1, int(souls) / parts))
	got.append("%d ISTANTI" % int(souls))
	# materiali per l'artigianato
	var kinds: Array = ["erba", "fungo", "legna", "minerale", "pelle", "osso"]
	kinds.shuffle()
	for i in (2 if gold else 1):
		var n := randi_range(2, 3) if gold else randi_range(1, 2)
		add_mat(str(kinds[i]), n)
		got.append("%d %s" % [n, str(kinds[i]).to_upper()])
	# a volte un consumabile
	if randf() < (0.5 if gold else 0.25):
		var it: String = ["arrosto", "infuso", "pelle", "forza", "fuoco"][randi() % 5]
		add_item(it, 1)
		got.append(it.to_upper())
	# oggetti rari
	if randf() < (0.4 if gold else 0.07):
		drop_loot(p.position + Vector2(randf_range(-6, 6), randf_range(2, 8)), Rpg.random_weapon([0, 70, 27, 3] if gold else [65, 30, 5, 0]))
		got.append("UN'ARMA")
	if randf() < (0.18 if gold else 0.015):
		drop_relic(p.position)
		got.append("UNA RELIQUIA")
	if randf() < (0.15 if gold else 0.03):
		var tm := loot_tome()
		if not tm.is_empty():
			drop_loot(p.position + Vector2(randf_range(-8, 8), randf_range(2, 10)), tm)
			got.append("UN TOMO")
	if gold and randf() < 0.25:
		grant_grace()
		return   # la grazia ha gia' il suo messaggio
	say(("SCRIGNO PREZIOSO: " if gold else "SCRIGNO: ") + ", ".join(got))


func maybe_drop(pos: Vector2, w_chance: float, weights: Array, tome_chance: float) -> void:
	if randf() < w_chance:
		drop_loot(pos + Vector2(randf_range(-6, 6), randf_range(2, 8)), Rpg.random_weapon(weights))
	if randf() < tome_chance:
		drop_loot(pos + Vector2(randf_range(-8, 8), randf_range(2, 10)), loot_tome())


func take_item(p: Prop) -> void:
	var it: Dictionary = p.item
	if it["k"] == "shard":
		bind_spirit(str(it["id"]))
	elif it["k"] == "relic":
		var rid: String = it["id"]
		relic_gain(rid, 1)
		var inf: Dictionary = Relics.info(rid)
		player.apply_stats()
		say("RELIQUIA: %s  x%d   %s%s" % [inf["n"], player.relic_own(rid), inf["d"], "" if player.relic_eq.has(rid) else "   (IN BORSA: INDOSSALA CON I)"])
		snd("level")
		save_game()
	elif it["k"] == "tome":
		var sp: String = it["s"]
		if not player.known.has(sp):
			player.known.append(sp)
		player.ensure_slot3()
		say("MAGIA APPRESA: %s   (al campo: Z / X per assegnarla)" % Loc.t(str(Rpg.SPELLS[sp]["n"])))
		snd("level")
	elif it["k"] == "a":
		if player.bag_free() <= 0:
			say("BORSA PIENA: LIBERA SPAZIO CON I")
			return
		player.bag.append({"k": "a", "a": it["a"]})
		say("IN BORSA: %s" % str(it["a"]["n"]))
		snd("page")
	else:
		if player.wslots[1] == null:
			player.wslots[1] = it
			player.wcur = 1
			say("EQUIPAGGIATO: %s  [%s]" % [Rpg.wname(it), Rpg.RARITY[int(it["r"])]["n"]])
		elif player.bag_free() > 0:
			player.bag.append({"k": "w", "w": it})
			say("IN BORSA: %s  [%s]   (I PER EQUIPAGGIARE)" % [Rpg.wname(it), Rpg.RARITY[int(it["r"])]["n"]])
		else:
			say("BORSA PIENA: LIBERA SPAZIO CON I")
			return
		player.refresh_weapon()
		snd("page")
	props.erase(p)
	p.queue_free()


func cycle_spell(slot: int) -> void:
	var k: Array = player.known
	if k.size() < 2:
		return
	var i := k.find(player.spells[slot])
	for n in k.size():
		i = (i + 1) % k.size()
		if not player.spells.has(k[i]):
			player.spells[slot] = k[i]
			break
	snd("page")


# ------------------------------------------------------------------ modalita' Orda e Tattica
func spawn_allies() -> void:
	clear_allies()
	var n := mini(8, 2 + player.lv / 6)
	for i in n:
		var a := Ally.new()
		a.setup(self)
		a.idx = i
		a.count = n
		a.position = player.position + Vector2.from_angle(TAU * i / n) * 26.0
		ents.add_child(a)
		allies.append(a)
	burst(player.position, Color(0.5, 0.85, 1.0), 20, 60.0, 0.5)


func clear_allies() -> void:
	for a in allies:
		if is_instance_valid(a):
			burst(a.position, Color(0.5, 0.85, 1.0), 8, 40.0, 0.4)
			a.queue_free()
	allies.clear()


func order_rally(pos: Vector2) -> void:
	for a in allies:
		a.mode = "rally"
		a.rally = pos + Vector2(randf_range(-14, 14), randf_range(-14, 14))
	burst(pos, Color(0.6, 0.9, 1.0), 12, 40.0, 0.4)
	snd("page")


func order_follow() -> void:
	for a in allies:
		a.mode = "follow"
	snd("page")


## chi attaccano i nemici: il giocatore, o un alleato vicino
func pick_target(pos: Vector2) -> Node2D:
	var best: Node2D = player
	var bd2 := pos.distance_squared_to(player.position)
	if bd2 > 4900.0 and Gesti.chiamato(pos):      # la campana suona: si va li'
		return Gesti.esca
	# i paesani si fanno attaccare: chi combatte da 70 px, chiunque altro solo se gli si e' a un passo
	if area == "world":
		for v in villagers:
			if not is_instance_valid(v) or v.dead or not v.visible or v.echo:
				continue
			var vd2 := pos.distance_squared_to(v.position)
			if vd2 < bd2 and vd2 < (4900.0 if v.state == "fight" else 900.0):
				best = v
				bd2 = vd2
	if allies.is_empty():
		return best
	for a in allies:
		if not is_instance_valid(a) or a is CaneAlleato:
			continue      # il cane della vetta i nemici lo evitano: un segnale (cane_alleato.gd)
		var d2 := pos.distance_squared_to(a.position)
		if d2 < bd2 and d2 < 4900.0:
			best = a
			bd2 = d2
	return best


func clear_horde() -> void:
	horde_age = 0.0
	for e in enemies.duplicate():
		if e.horde:
			burst(e.position, Color(0.8, 0.2, 0.3), 8, 40.0, 0.4)
			enemies.erase(e)
			e.queue_free()


func horde_update(real: float) -> void:
	if side_scroll_active:
		return
	if player.zmode != 1:
		return
	horde_age += real
	horde_t -= real
	if horde_t > 0.0:
		return
	var big := Story.barn_assault_active(self)
	var elapsed := BarnMission.elapsed(self) if big else 0.0
	var long_assault := big and StoryClock.on(self)
	var wave_now := BarnMission.wave(self) if long_assault else 0
	if wave_now == 3:
		return      # la pausa fra la seconda e la terza ondata
	horde_t = maxf(1.3, 2.5 - elapsed / 100.0) if big else maxf(0.7, 1.6 - horde_age / 60.0)
	if long_assault:
		horde_t = [0.0, 3.2, 2.5, 0.0, 2.2, 4.0][wave_now]
	var alive := 0
	for e in enemies:
		if e.horde:
			alive += 1
	var cap := mini(14, 6 + int(elapsed / 15.0)) if big else mini(110, 45 + int(horde_age / 3.0))
	if long_assault:
		cap = [0, 8, 12, 0, 13, 6][wave_now]
	if alive >= cap:
		return
	var pool: Array = []
	var tint := Color.WHITE
	if area == "world":
		var pc := Vector2i(floori(player.position.x / Game.TS), floori(player.position.y / Game.TS))
		var b: Dictionary = Game.BIO[biome[idx(pc)] if inb(pc) else 1]
		pool = b["pool"]
		tint = b["tint"]
	else:
		pool = Game.BIO[int(dun.get("bio", 1))]["pool"]
	# a gruppi: ogni ondata arriva da una o due direzioni, appena fuori dallo schermo
	var wave_size := 3 + mini(2, int(elapsed / 40.0)) if big else 6 + player.lv / 6 + int(horde_age / 15.0)
	var n := mini(cap - alive, wave_size)
	var dirs: Array = [randf() * TAU]
	if n > 8 or (long_assault and wave_now >= 2):
		dirs.append(dirs[0] + PI + randf_range(-0.8, 0.8))
	var spawn_min := 140.0 if big else 250.0
	var spawn_max := 210.0 if big else 330.0
	var fallback_min := 140.0 if big else 220.0
	var fallback_max := 210.0 if big else 320.0
	for i in n:
		var a0: float = dirs[i % dirs.size()]
		for att in 12:
			var pos := player.position + Vector2.from_angle(a0 + randf_range(-0.6, 0.6)) * randf_range(spawn_min, spawn_max)
			if att >= 8:
				pos = player.position + Vector2.from_angle(randf() * TAU) * randf_range(fallback_min, fallback_max)
			if free_at(pos, 5.0):
				var kind := (BarnMission.enemy_kind(self) if long_assault else Story.barn_horde_enemy_kind()) if big else str(pool[randi() % pool.size()])
				var e := spawn_enemy(kind, pos, 0.55, false, tint)
				e.horde = true
				e.dmg *= 0.75
				e.awake = true
				e.set_process(true)
				break


func spawn_hazard(pos: Vector2, r: float, delay: float, life: float, d: float, tick: float, col: Color, slow := 0.0) -> void:
	var h := Hazard.new()
	h.setup(self, r, delay, life, d, tick, col, slow)
	h.position = pos
	if str(area) == CosaBoss.AREA:      # anche gli assimilati: nella tana mai pentacoli; con la camera bassa l'avviso e' il corpo
		h.forma = 1 if CosaBoss.fase_camera() == 2 else 3
		h.nascosto = h.forma == 3
	fx.add_child(h)


func chain_mult() -> float:
	return minf(3.0, 1.0 + 0.1 * chain)


func chain_break() -> void:
	chain = 0
	chain_t = 0.0


func add_champion(c: Vector2i, extra := 1.0) -> void:
	if area == "world" and PaesePalude.al_sicuro(Vector2(c)):
		c.y = SEEDS[3].y + 29      # fuori dal paese sulle palafitte, sulla via del sud
	var bi: int = biome[idx(c)] if area == "world" else int(dun["bio"])
	var pool: Array = CHAMP_POOL[bi]
	if pool.is_empty():
		return
	var cc := free_near(c)
	var dist := Vector2(cc).distance_to(Vector2(SEEDS[0])) / WS if area == "world" else 20.0
	spawns.append({"k": pool[pop_rng.randi() % pool.size()], "pos": cell_pos(cc),
		"mult": (1.0 + int(Game.BIO[bi]["tier"]) * 0.2) * extra, "elite": false, "tint": Color.WHITE})


func snd(n: String) -> void:
	if sfx_node != null:
		sfx_node.play(n)


## come snd, ma con un nome piu' specifico (per esempio "kill_goblin", "cast_fulmine"): se non c'e' un file con quel nome
## si usa il suono generico `fallback`
func snd2(n: String, fallback: String) -> void:
	if sfx_node != null:
		sfx_node.play(n, 0.0, fallback)


func interact(p) -> void:
	match p.kind:
		"res_erba", "res_fungo", "res_legna", "res_minerale":
			gather(p)
		"villager":
			open_dialog(p)
		"qitem":
			var qq: String = p.item.get("qid", "")
			if quest_state(qq) == "active":
				qp()[qq]["p"] = 1
				props.erase(p)
				p.queue_free()
				snd("page")
				say("HAI RITROVATO L'OGGETTO: TORNA DA CHI TE L'HA CHIESTO")
				save_game()
			else:
				say("UN FAGOTTO ABBANDONATO. NON SAI COSA FARNE")
		"bonfire":
			rest(p)
		"dig":
			dig_up(p)
		"bed_top":
			rest(p)
		"elder":
			if not Story.village_free(self):
				say(Story.elder_line(self))
				return
			if Campaign.talk_elder(self):
				return
			say(LORE[elder_i % LORE.size()])
			elder_i += 1
			if journey_step() == 0 and persist["bosses"].has("boss_jailer"):
				journey_advance("L'ANZIANO: FUORI C'E' PIU' DI QUEL CHE VEDI. CERCA I DIARI: RACCONTANO COME FINI' TUTTO", 60, 0, 0)
		"npc":
			talk(p)
		"loot":
			take_item(p)
		"door":
			returns[p.dest] = p.cell
			change_area(p.dest)
		"exit":
			change_area("world")
		"gate_top":
			gate_try(p)
		"stairs_top":
			use_stairs(p)
		"bell":
			for a in arenas:
				if a["def"]["mode"] == "bell" and (a["pos"] as Vector2).distance_to(p.position) < 40.0:
					if a["done"]:
						say("LA CAMPANA TACE")
					elif a["active"]:
						say("LA SFIDA E' GIA' IN CORSO")
					else:
						arena_start(a)
		"shrine":
			var cost: int = int(p.item.get("cost", 200))
			if p.opened:
				say("L'ALTARE E' GIA' SAZIO")
			elif player.souls < cost:
				say("OFFERTA INSUFFICIENTE: SERVONO %d ISTANTI" % cost)
			else:
				player.souls -= cost
				p.opened = true
				persist["opened"][key(p.cell)] = true
				p.spr.modulate = Color(0.5, 0.5, 0.6)
				snd("buy")
				burst(p.position, Color(0.5, 0.7, 1.0), 24, 60.0, 0.6)
				drop_relic(p.position + Vector2(0, 8))
				say("L'ALTARE ACCETTA L'OFFERTA")
				save_game()
		"key":
			persist["opened"]["key:sigilli"] = true
			props.erase(p)
			block.erase(p.cell)
			p.queue_free()
			snd("level")
			say("HAI TROVATO LA CHIAVE DEI SIGILLI")
			save_game()
		"lever":
			if not persist["opened"].has("lever:sanat"):
				persist["opened"]["lever:sanat"] = true
				p.spr.modulate = Color(0.6, 0.6, 0.7)
				p.spr.flip_h = true
				snd("slam")
				say("UN CLANGORE LONTANO: I CANCELLI DEL SANATORIO SI APRONO")
				save_game()
			else:
				say("LA LEVA E' GIA' ABBASSATA")
		"portal":
			if ForgeColpo.chiusa(self):
				say("PRIMA SI SALDA IL CONTO")
				return
			if p.dest == "world" and area == "d0" and not persist["bosses"].has("boss_jailer"):
				say("LA PORTA E' SBARRATA: IL CARCERIERE TIENE LA CHIAVE")
				return
			if p.dest == "d7":      # il campanile si affronta con la scalata (campaign.gd)
				say("IL PORTALE E' MURATO DALLE MACERIE")
				return
			if TemporalLocks.door_sealed(self, p.dest):
				TemporalLocks.touch_door(self)
				return
			if p.dest == "dF" and Campaign.crypt_sealed(self):
				say("LA CRIPTA NON SI APRE: PRIMA C'E' ALTRO DA FARE")
				return
			if p.dest == "dF" and guardians < 3:
				say("SIGILLATO: SCONFIGGI I TRE CUSTODI  (%d / 3)" % guardians)
			else:
				if p.dest == "d3" and ForgeColpo.deve_esserci(self):      # la tappa del Colosso: le Forge del colpo al deposito
					returns[ForgeColpo.AREA] = p.cell
					change_area(ForgeColpo.AREA)
					return
				if p.dest == "d5" and CosaBoss.deve_esserci(self):      # il cane e' passato di qui: oltre la frattura c'e' la Cosa
					returns[CosaBoss.AREA] = p.cell
					change_area(CosaBoss.AREA)
					return
				change_area(p.dest)


func change_area(dest: String) -> void:
	if side_scroll_active:
		return
	if state != "play":
		return
	ChronoBubble.consegna(self)
	state = "fade"
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.35)
	# la prima uscita dalle celle genera tutto il mondo: schermata col titolo invece del nero
	if dest == "world" and (area == "d0" or world_cache.is_empty()) and loading_enabled():
		tw.tween_callback(_change_with_loading.bind(dest))
		return
	tw.tween_callback(_do_change.bind(dest))
	tw.tween_property(fade, "color:a", 0.0, 0.4)
	tw.tween_callback(func(): if state == "fade": state = "play")


func _change_with_loading(dest: String) -> void:
	fade.color.a = 0.0      # il velo nero sta sopra l'HUD e coprirebbe la schermata
	phase = 0
	await begin_loading(area in ["d0", Voce.AREA] and dest == "world" and not persist.has(StoryClock.T0))
	_do_change(dest)
	await end_loading("play")
	msg_t = 3.0             # il nome della zona non deve scadere dietro la schermata


func _do_change(dest: String) -> void:
	ChronoBubble.consegna(self)
	var prev := area
	build_area(dest)
	if dest == "world":
		if prev in ["d0", Voce.AREA]:
			last_fire = {"area": "world", "cell": SEEDS[0] + Vector2i(3, 0)}
		if prev == Voce.AREA:      # si esce dalla porta delle Celle
			returns[prev] = ENTR["d0"]
		var c: Vector2i = returns.get(prev, SEEDS[0])
		ensure_area(cell_pos(c), 2)
		player.position = cell_pos(free_near(c + Vector2i(0, 1)))
		for d in doors:
			if d["dest"] == prev:
				lock_pos = d["pos"]
		say(Game.BIO[biome[idx(c)]]["n"])
		PaeseVivo.riassesta(self)      # mentre si era via il tempo e' passato
		if prev in ["d0", Voce.AREA]:
			Story.on_prison_exit(self)
	elif dest == CosaBoss.AREA:
		player.position = cell_pos(exit_cell) + Vector2(0, -24)
		say(dun["n"])
	elif dest == ForgeColpo.AREA or dest == CastelMalora.AREA:
		player.position = cell_pos(exit_cell) + Vector2(0, -24)
		say(dun["n"])
	elif dest.begins_with("int|"):
		player.position = cell_pos(exit_cell) + Vector2(0, -20)
		say(dun["n"])
	else:
		player.position = Vector2(center(rooms[0])) * Game.TS + Vector2(8, 36)
		say(dun["n"])
	player.cam.reset_smoothing()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://settings.cfg") != OK:
		return
	lingua_scelta = cfg.has_section_key("demo" if is_demo() else "game", "language")
	for k in settings.keys():
		if cfg.has_section_key("game", k):
			settings[k] = cfg.get_value("game", k)
	# voci di prova tolte dalle impostazioni: chi le aveva cambiate torna ai valori normali (il menu debug le cambia
	# solo per la partita in corso)
	for k: String in SOLO_PROVA:
		settings[k] = SOLO_PROVA[k]
	if is_demo() and lingua_scelta:
		settings["language"] = str(cfg.get_value("demo", "language"))
	if cfg.has_section_key("video", "fullscreen"):
		settings["full"] = bool(cfg.get_value("video", "fullscreen"))


func save_settings() -> void:
	if OS.get_cmdline_user_args().size() > 0:
		return
	var cfg := ConfigFile.new()
	cfg.load("user://settings.cfg")
	for k in settings.keys():      # stessa cartella del gioco completo: la lingua della demo sta per conto suo
		cfg.set_value("demo" if k == "language" and is_demo() else "game", k, settings[k])
	cfg.save("user://settings.cfg")


## lo splash dell'avvio e' disegnato dal motore nella finestra: cambiare modo di finestra prima del primo fotogramma lo
## lascia a meta' (bande o bordi non coperti). Si passa a schermo intero quando il gioco ha gia' disegnato i suoi fotogrammi.
var _fs_pronto := false
var _fs_atteso := false


func _fs_dopo_splash() -> void:
	for i in 3:
		await get_tree().process_frame
	_fs_pronto = true
	apply_settings()


func apply_settings() -> void:
	Materia.pixel(int(settings.get("grana", 2)))
	Materia.morbida = Materia.MORBIDEZZA[clampi(int(settings.get("morbida", 0)), 0, Materia.MORBIDEZZA.size() - 1)][1]
	W3D.aa_livello = clampi(int(settings.get("antialias", 0)), 0, 3)
	if skin is W3DSkin:
		(skin as W3DSkin).apply_contour()
		(skin as W3D).apply_aa()
	if OS.get_cmdline_user_args().size() == 0:
		if _fs_pronto:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if settings["full"] else DisplayServer.WINDOW_MODE_WINDOWED)
		elif not _fs_atteso:
			_fs_atteso = true
			_fs_dopo_splash()
	var mv: float = float(settings["master"]) / 10.0
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(mv, 0.0001)))
	AudioServer.set_bus_mute(0, mv <= 0.0)
	if sfx_node != null:
		sfx_node.set_levels(float(settings["sfx"]) / 10.0, float(settings["amb"]) / 10.0)
	show_fps = bool(settings["fps"])


func set_fullscreen(on: bool) -> void:
	settings["full"] = on
	apply_settings()
	save_settings()


## le scritte del mondo (insegne, tetto del benzinaio, pavimenti del castello) passano subito all'altra lingua
func lingua_nel_mondo() -> void:
	SorpreseModelli.cambia_lingua()
	if area_look.has("malora") and skin is W3DSkin:
		(skin as W3DSkin).built_area = ""      # il castello si rifa' da solo al prossimo fotogramma


func opt_change(dir: int) -> void:
	var o: Dictionary = OPTIONS[opt_sel]
	var k: String = o["k"]
	if o["t"] == "toggle":
		settings[k] = not bool(settings[k])
	elif o["t"] == "slider":
		settings[k] = clampi(int(settings[k]) + dir, 0, int(o["max"]))
	elif o["t"] == "list":
		settings[k] = posmod(int(settings[k]) + dir, (o["v"] as Array).size())
	elif o["t"] == "choice":
		var next := Loc.EN if Loc.language() == Loc.IT else Loc.IT
		settings[k] = next
		Loc.set_language(next)
		lingua_nel_mondo()
	else:
		return
	apply_settings()
	save_settings()
	if k == "vr":
		vr_riavvia()
		return
	if k == "sfx" or k == "master":
		snd("hit")
	else:
		snd("page")


## la VR va accesa all'avvio del motore (OpenXR): il gioco si rilancia da solo con o senza
## vero se questo avvio e' gia' quello con la VR (rilanciato da noi, oppure con --xr-mode e visore riconosciuto)
func vr_in_corso() -> bool:
	if OS.get_environment("TEMPORAMA_VR") == "1":
		return true
	var xr := XRServer.find_interface("OpenXR")
	return xr != null and xr.is_initialized()


func vr_riavvia() -> void:
	var args := PackedStringArray()
	if OS.has_feature("editor"):
		args.append_array(["--path", ProjectSettings.globalize_path("res://")])
	if bool(settings.get("vr", false)):
		args.append_array(["--xr-mode", "on"])
	OS.set_environment("TEMPORAMA_VR", "1" if bool(settings.get("vr", false)) else "0")   # il nuovo processo lo eredita: sa di essere gia' stato rilanciato
	OS.create_process(OS.get_executable_path(), args)
	chiudi_gioco()


func opt_activate() -> void:
	var o: Dictionary = OPTIONS[opt_sel]
	match o["k"]:
		"ctrl":
			ctrl_from = "options"
			state = "controls"
		"remap":
			remap_sel = 0
			remap_col = 0
			remap_wait = false
			remap_msg = ""
			state = "remap"
		"back":
			state = opt_from
			if opt_from == "title":
				in_title_menu = false
		_:
			opt_change(1)


var skin: Node = null


func toggle_skin() -> void:
	if skin != null and is_instance_valid(skin):
		skin.queue_free()
		skin = null
		say("GRAFICA 2D")
		return
	skin = W3DSkin.new()
	skin.gm = self
	skin.process_priority = 100
	add_child(skin)
	say("GRAFICA 3D")


## il menu debug e' nascosto: si apre solo con Ctrl+Maiusc+Alt+F2, o col pad LB + RB tenuti e SELECT. Sta in _input perche'
## deve valere ovunque, anche nelle scene che si prendono i tasti: se ce n'e' una in corso la chiude e poi si apre
func _debug_input(ev: InputEvent) -> bool:
	if is_demo():
		return false
	var pad_debug: bool = ev is InputEventJoypadButton and ev.pressed and ev.button_index == JOY_BUTTON_BACK \
			and Input.is_joy_button_pressed(ev.device, JOY_BUTTON_LEFT_SHOULDER) and Input.is_joy_button_pressed(ev.device, JOY_BUTTON_RIGHT_SHOULDER)
	if not pad_debug and not (ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_F2 and ev.ctrl_pressed and ev.shift_pressed and ev.alt_pressed):
		return false
	if state == "debug":
		state = debug_return_state
	elif state in ["play", "pause", "dialog", "story", "map", "journal", "bestiary", "menu", "fade", "cine", "cutscene"]:
		_debug_apri()
	return true


func _debug_apri() -> void:
	if DebugFasi.scena_in_corso(self):
		await DebugFasi.ferma_scene(self)
	if not state in ["play", "pause", "dialog", "story", "map", "journal", "bestiary", "menu"]:
		return      # un passaggio fra due aree: si apre appena finito
	if mission_test_active:
		_mission_test_restore()
	_debug_build_list()
	debug_return_state = state
	state = "debug"


func _input(ev: InputEvent) -> void:
	if _debug_input(ev):
		get_viewport().set_input_as_handled()
		return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		var fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		if ev.keycode == KEY_F11 or (ev.keycode == KEY_ENTER and ev.alt_pressed):
			set_fullscreen(not fs)
			get_viewport().set_input_as_handled()
			return
	if ev is InputEventJoypadButton or (ev is InputEventJoypadMotion and absf(ev.axis_value) > 0.25):
		use_pad = true
	elif ev is InputEventKey or ev is InputEventMouseButton or (ev is InputEventMouseMotion and ev.relative.length() > 2.0):
		use_pad = false      # catturare il mouse (prima persona) genera un movimento nullo: non conta
	# col pad il cursore sparisce (a schermo intero restava in mezzo); torna appena si muove il mouse
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if use_pad else Input.MOUSE_MODE_VISIBLE
	if Tutorial.frozen != null and Tutorial.throw_input(self, ev):
		get_viewport().set_input_as_handled()
		return


func _activate_pause_selection() -> void:
	match pause_sel:
		0:
			state = "play"
		1:
			state = "play"
			open_map()
		2:
			Journal.apri(self, 0)
		3:
			open_bestiary()
		4:
			opt_from = "pause"
			opt_sel = 0
			in_title_menu = false
			state = "options"
		5:
			ctrl_from = "pause"
			state = "controls"
		6:
			save_game()
			Engine.time_scale = 1.0
			get_tree().reload_current_scene()
		_:
			save_game()
			chiudi_gioco()


func _activate_title_selection() -> void:
	var voci := title_options()
	match str(voci[clampi(title_sel, 0, voci.size() - 1)]):
		"CONTINUA":
			start_game(title_save)
		"NUOVA PARTITA":
			start_game({}, "negromante")      # si gioca solo con Kilgore
		"ESCI":
			chiudi_gioco()
		"NIGHT OF THE LIVING DEBT":
			NightDebt.avvia(self)
		_:
			opt_from = "title"
			opt_sel = 0
			in_title_menu = true
			state = "options"


## ---- rimappatura tasti
func _remap_activate() -> void:
	if remap_sel >= Keybinds.ACTIONS.size():
		Keybinds.reset_all()
		remap_msg = "COMANDI RIPRISTINATI"
		snd("page")
		return
	if remap_col == 1 and not Keybinds.can_pad(str(Keybinds.ACTIONS[remap_sel][0])):
		remap_msg = "QUESTO COMANDO USA LO STICK: NON SI CAMBIA"
		return
	remap_wait = true
	remap_msg = ""
	snd("page")


func _remap_input(ev: InputEvent) -> void:
	if remap_wait:
		if ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_ESCAPE:
			remap_wait = false
			get_viewport().set_input_as_handled()
			return
		if Keybinds.accepts(ev, remap_col == 1):
			var act := str(Keybinds.ACTIONS[remap_sel][0])
			var sw := Keybinds.assign(act, ev, remap_col == 1)
			remap_wait = false
			remap_msg = "SCAMBIATO CON: " + sw if sw != "" else "COMANDO ASSEGNATO"
			snd("page")
		elif ev is InputEventKey and ev.pressed and not ev.echo:
			remap_msg = "TASTO RISERVATO, SCEGLINE UN ALTRO"
		get_viewport().set_input_as_handled()
		return
	var n := Keybinds.ACTIONS.size() + 1
	if ev.is_action_pressed("ui_down"):
		remap_sel = (remap_sel + 1) % n
	elif ev.is_action_pressed("ui_up"):
		remap_sel = (remap_sel + n - 1) % n
	elif ev.is_action_pressed("ui_left") or ev.is_action_pressed("ui_right"):
		remap_col = 1 - remap_col
	elif ev.is_action_pressed("ui_accept") and not (ev is InputEventMouseButton):
		_remap_activate()
	elif ev.is_action_pressed("ui_cancel"):
		state = "options"


func _handle_menu_click(pos: Vector2) -> bool:
	if state == "mission_test":
		if pos.x < 18.0 or pos.x > 462.0 or pos.y < 47.0 or pos.y >= 200.0:
			return false
		var row := floori((pos.y - 47.0) / 17.0)
		var index := mission_test_first() + row
		if index < 0 or index >= mission_test_entries.size():
			return false
		mission_test_sel = index
		_mission_test_launch_selected()
		return true
	if state == "options":
		if pos.x < 70.0 or pos.x > 410.0:
			return false
		var first := clampi(opt_sel - 7, 0, maxi(0, OPTIONS.size() - 15))
		var row := floori((pos.y - 49.0) / 12.5)
		if row < 0 or first + row >= OPTIONS.size() or pos.y >= 61.0 + row * 12.5:
			return false
		opt_sel = first + row
		var option: Dictionary = OPTIONS[opt_sel]
		if option["t"] == "slider":
			var max_value := int(option["max"])
			var x0 := 70.0 + (340.0 - 22.0 - max_value * 8.0)
			var value := clampi(floori((pos.x - x0) / 8.0) + 1, 0, max_value)
			settings[option["k"]] = value
			apply_settings()
			save_settings()
			snd("page")
		elif option["t"] in ["toggle", "choice", "list"]:
			opt_change(1)
		else:
			opt_activate()
		return true
	if state == "pause":
		var row := floori((pos.y - 61.0) / 17.0)
		if pos.x < 87.0 or pos.x > 269.0 or row < 0 or row >= 8:
			return false
		pause_sel = row
		_activate_pause_selection()
		return true
	if state == "title":
		var count := title_options().size()
		var row := floori((pos.y - (Hud.titolo_y(count) - 11.0)) / Hud.TIT_PASSO)
		if absf(pos.x - Titolo.CENTRO.x) > 92.0 or row < 0 or row >= count:
			return false
		title_sel = row
		_activate_title_selection()
		return true
	if state == "pick" and not run_mode:
		var ri := floori((pos.y - 54.0) / 24.0)
		if pos.x < 18.0 or pos.x > 284.0 or ri < 0 or ri >= picks.size():
			return false
		pick_sel = ri
		choose(ri)
		return true
	if state == "pick":
		if pos.y < 52.0 or pos.y > 202.0 or pos.x < 14.0 or pos.x > 466.0:
			return false
		var row := floori((pos.x - 14.0) / 154.0)
		if row < 0 or row >= picks.size() or pos.x >= 160.0 + row * 154.0:
			return false
		choose(row)
		return true
	if state == "travel":
		if pos.x < 90.0 or pos.x > 390.0 or pos.y < 58.0 or pos.y >= 223.0:
			return false
		var first := clampi(travel_sel - 5, 0, maxi(0, travel_list.size() - 11))
		var row := floori((pos.y - 58.0) / 15.0)
		var index := first + row
		if index < 0 or index >= travel_list.size():
			return false
		travel_sel = index
		travel_to(travel_list[index])
		return true
	if state == "craft":
		# schede in alto; righe delle scelte a sinistra (meta' sinistra = indietro, destra = avanti); CREA sotto
		var largh := 372.0 / Forge.TABS.size()
		if pos.y >= 61.0 and pos.y < 76.0 and pos.x >= 54.0 and pos.x < 426.0:
			craft_tab = clampi(floori((pos.x - 54.0) / largh), 0, Forge.TABS.size() - 1)
			craft_row = 0
			return true
		var nsl: int = Forge.slots(craft_tab).size()
		var ri := floori((pos.y - 80.0) / 15.0)
		if pos.x >= 50.0 and pos.x < 242.0 and ri >= 0 and ri < nsl:
			craft_row = ri + 1
			craft_step(1 if pos.x >= 188.0 else -1)
			return true
		if pos.x >= 50.0 and pos.x < 242.0 and ri == nsl:
			craft_row = nsl + 1
			craft_make()
			return true
		return false
	if state == "controls":
		state = ctrl_from
		return true
	if state == "remap":
		if remap_wait:
			return true
		var rrow := floori((pos.y - 56.0) / 9.6)
		if rrow < 0 or rrow > Keybinds.ACTIONS.size():
			return false
		remap_sel = rrow
		if rrow < Keybinds.ACTIONS.size():
			remap_col = 1 if pos.x >= 340.0 and Keybinds.can_pad(str(Keybinds.ACTIONS[rrow][0])) else 0
		_remap_activate()
		return true
	if state == "dialog":
		# le zone sono quelle disegnate (hud.gd); con una sola risposta basta toccare il riquadro
		var option_index := (hud as Hud).dialogo_a(pos, (dlg.get("opts", []) as Array).size())
		if option_index < 0:
			return false
		dlg["sel"] = option_index
		dialog_confirm()
		return true
	if state == "menu":
		if pos.x < 154.0 or pos.x > 418.0:
			return false
		if pos.y >= 59.0 and pos.y < 131.0:      # le quattro voci del campo, come le disegna hud.gd
			match floori((pos.y - 59.0) / 18.0):
				0:
					try_level_up()
				1:
					craft_open()
				2:
					open_travel()
				3:
					state = "play"
		elif pos.y >= 145.0 and pos.y < 171.0:
			cycle_spell(floori((pos.y - 145.0) / 13.0))
		else:
			return false
		return true
	if state == "results":
		Engine.time_scale = 1.0
		get_tree().reload_current_scene()
		return true
	return false


## apre l'editor di sviluppo (CryptEditor.exe accanto al gioco). Voce nascosta: F10 in qualsiasi momento, e voce nel menu del titolo
func launch_editor() -> void:
	var exe_dir := OS.get_executable_path().get_base_dir()
	for c in [exe_dir.path_join("CryptEditor.exe"), exe_dir.path_join("editor/CryptEditor.exe"), exe_dir.path_join("../build/CryptEditor.exe")]:
		if FileAccess.file_exists(c):
			OS.create_process(c, ["--", "--gameexe=" + OS.get_executable_path()])
			return
	OS.alert("CryptEditor.exe non trovato accanto al gioco.", "Editor")


func _unhandled_input(ev: InputEvent) -> void:
	if state == "mission_test":
		if ev.is_action_pressed("ui_down"):
			mission_test_sel = (mission_test_sel + 1) % mission_test_entries.size()
		elif ev.is_action_pressed("ui_up"):
			mission_test_sel = (mission_test_sel + mission_test_entries.size() - 1) % mission_test_entries.size()
		elif ev.is_action_pressed("ui_accept") and not (ev is InputEventMouseButton):
			_mission_test_launch_selected()
			return
		elif ev.is_action_pressed("ui_cancel"):
			state = mission_test_return_state
			return
		if ev is InputEventKey or ev is InputEventJoypadButton:
			return
	if _ufo_input(ev):
		get_viewport().set_input_as_handled()
		return
	if _view_input(ev):      # prima del blocco qui sotto: deve valere anche nella radura
		get_viewport().set_input_as_handled()
		return
	if side_road != null and state == "play" and ((ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE) \
			or (ev is InputEventJoypadButton and ev.pressed and ev.button_index == JOY_BUTTON_START)):
		side_run_stop(false)
		get_viewport().set_input_as_handled()
		return
	# durante lo scorrimento i tasti sono delle mosse, ma solo mentre si gioca: menu e dialoghi aperti li ricevono sempre
	if side_scroll_active and state == "play" and (ev is InputEventKey or ev is InputEventJoypadButton or ev is InputEventMouseButton):
		if side_road == null and ((ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE) \
				or (ev is InputEventJoypadButton and ev.pressed and ev.button_index == JOY_BUTTON_START)):
			state = "pause"      # nella radura si puo' mettere in pausa
			pause_sel = 0
			snd("page")
		return
	if state == "debug":
		var rows: Array = DebugMenu.page(self)
		var clic: bool = ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT
		if ev is InputEventMouseButton and ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
			var verso := 1 if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
			debug_row = DebugMenu.valida(self, clampi(debug_row + verso, 0, rows.size() - 1), verso)
			return
		if clic:
			var toccata := DebugMenu.riga_a(self, ev.position - hud.position, rows.size())
			if toccata < 0 or str(rows[toccata][0]) == "#":
				return
			debug_row = toccata
		if rows.is_empty():
			debug_group = -1
			return
		if ev.is_action_pressed("ui_down", true):
			debug_row = DebugMenu.valida(self, debug_row + 1)
		elif ev.is_action_pressed("ui_up", true):
			debug_row = DebugMenu.valida(self, debug_row - 1, -1)
		elif ev.is_action_pressed("ui_page_down"):
			debug_row = DebugMenu.valida(self, mini(debug_row + 10, rows.size() - 1), -1)
		elif ev.is_action_pressed("ui_page_up"):
			debug_row = DebugMenu.valida(self, maxi(debug_row - 10, 0))
		elif ev.is_action_pressed("ui_cancel") or ev.is_action_pressed("ui_left"):
			if debug_group >= 0:            # dal gruppo si torna all'elenco dei gruppi
				debug_group = -1
				debug_row = debug_group_row
			elif ev.is_action_pressed("ui_cancel"):
				state = debug_return_state
		elif clic or (ev.is_action_pressed("ui_accept") and not (ev is InputEventMouseButton)) or (debug_group < 0 and ev.is_action_pressed("ui_right")):
			var selected: String = str(rows[clampi(debug_row, 0, rows.size() - 1)][0])
			if debug_group < 0:
				debug_group_row = debug_row
				debug_group = int(selected)
				debug_row = DebugMenu.valida(self, 0)
			elif selected.begins_with("fase:"):
				DebugFasi.avvia(self, selected.trim_prefix("fase:"))
			elif selected.begins_with("debug_action:"):
				_debug_activate_function(selected.trim_prefix("debug_action:"))
				if state == "debug":      # si e' rimasti nel menu: le voci dicono lo stato di adesso
					_debug_build_list()
			elif selected.begins_with("debug_mode:"):
				_debug_activate_mode(selected.trim_prefix("debug_mode:"))
			elif selected.begins_with("mission_test:"):
				mission_test_sel = int(selected.trim_prefix("mission_test:"))
				_mission_test_launch_selected()
			else:
				DebugFasi.vai(self, "dentro", selected)
		return
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_F5 and not is_demo() and state == "play" and area in ["d0", Voce.AREA] and not persist["bosses"].has("boss_jailer"):
		skip_d0()
		return
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_F10:
		return     # il vecchio editor 2D non c'e' piu': l'editor del mondo e' dentro il gioco (F12)
	if ev is InputEventJoypadButton and ev.button_index == JOY_BUTTON_BACK and state == "play":
		if ev.pressed:
			inv_back_t = 0.0
			inv_back_used = false
		else:
			if not inv_back_used:
				if inv_open:
					inv_toggle()
				elif InputMap.event_is_action(ev, "swap"):
					player.swap_weapon()
				else:
					item_cycle()
			inv_back_t = -1.0
		return
	if inv_open:
		if state != "play":
			inv_open = false
		elif inv_input(ev):
			get_viewport().set_input_as_handled()
			return
	if state == "play" and ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_I:
		inv_toggle()
		return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		if _handle_menu_click(ev.position - hud.position):
			get_viewport().set_input_as_handled()
			return
	if state == "dialog":
		var n: int = (dlg.get("opts", []) as Array).size()
		if n == 0:      # finestra rimasta senza testo: non deve bloccare la partita
			dialog_close()
			return
		if ev.is_action_pressed("ui_left") or ev.is_action_pressed("ui_up"):
			dlg["sel"] = (int(dlg["sel"]) + n - 1) % n
		elif ev.is_action_pressed("ui_right") or ev.is_action_pressed("ui_down"):
			dlg["sel"] = (int(dlg["sel"]) + 1) % n
		elif (ev.is_action_pressed("ui_accept") and not (ev is InputEventMouseButton)) or ev.is_action_pressed("interact"):
			dialog_confirm()
		elif ev.is_action_pressed("ui_cancel"):
			dialog_close()
		return
	if state == "demo_end":
		if Time.get_ticks_msec() / 1000.0 - demo_t0 > 3.0 and ((ev is InputEventKey and ev.pressed and not ev.echo) or (ev is InputEventJoypadButton and ev.pressed)):
			Engine.time_scale = 1.0
			get_tree().reload_current_scene()
		return
	if state == "alba":
		if ev.is_action_pressed("ui_up") or ev.is_action_pressed("ui_down"):
			NightDebt.scelta = 1 - NightDebt.scelta
		elif Time.get_ticks_msec() - NightDebt.alba_da < 900:
			pass
		elif ev.is_action_pressed("ui_accept") and not (ev is InputEventMouseButton):
			NightDebt.scegli(self, NightDebt.scelta)
		return
	if state == "results":
		if (ev is InputEventKey and ev.pressed and not ev.echo) or (ev is InputEventJoypadButton and ev.pressed):
			Engine.time_scale = 1.0
			get_tree().reload_current_scene()
		return
	if state == "story":
		if (ev is InputEventKey and ev.pressed and not ev.echo) or (ev is InputEventJoypadButton and ev.pressed) or (ev is InputEventMouseButton and ev.pressed):
			state = "play"
			snd("page")
		return
	if state == "journal":
		Journal.input(self, ev)
		return
	if state == "bestiary":
		var n := Bestiary.ENTRIES.size()
		if ev.is_action_pressed("ui_right"):
			beast_sel = (beast_sel + 1) % n
		elif ev.is_action_pressed("ui_left"):
			beast_sel = (beast_sel + n - 1) % n
		elif ev.is_action_pressed("ui_down"):
			beast_sel = mini(n - 1, beast_sel + 7)
		elif ev.is_action_pressed("ui_up"):
			beast_sel = maxi(0, beast_sel - 7)
		elif (ev is InputEventKey and ev.pressed and not ev.echo and (ev.keycode == KEY_B or ev.keycode == KEY_ESCAPE)) or ev.is_action_pressed("ui_cancel") \
				or (ev is InputEventJoypadButton and ev.pressed and ev.button_index == JOY_BUTTON_START):
			state = "play"
			snd("page")
		elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			var cp: Vector2 = hud.get_local_mouse_position()
			var ci := floori((cp.x - 16.0) / 31.0)
			var ri := floori((cp.y - 40.0) / 31.0)
			if ci >= 0 and ci < 7 and ri >= 0 and ri < 6:
				var quale := (ri + (hud as Hud).bestie_prima()) * 7 + ci
				if quale < n:
					beast_sel = quale
		return
	if state == "map":
		if (ev is InputEventKey and ev.pressed and not ev.echo and (ev.keycode == KEY_M or ev.keycode == KEY_ESCAPE)) or ev.is_action_pressed("ui_cancel") \
				or (ev is InputEventJoypadButton and ev.pressed and ev.button_index in [JOY_BUTTON_START, JOY_BUTTON_BACK]):
			state = "play"
			snd("page")
		elif ev.is_action_pressed("interact") or (ev.is_action_pressed("ui_accept") and not (ev is InputEventMouseButton)) \
				or (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
			map_zoom = 1 - map_zoom if area != CastelMalora.AREA else (map_zoom + 1) % 3
			map_pan = Vector2.ZERO
			snd("page")
		return
	if state == "play":
		if (ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE) or (ev is InputEventJoypadButton and ev.pressed and ev.button_index == JOY_BUTTON_START):
			state = "pause"
			pause_sel = 0
			snd("page")
		elif ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_M and not inv_open:
			open_map()
		elif ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_B and not inv_open:
			open_bestiary()
		elif ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_J and not inv_open:
			Journal.apri(self, 0)
		return
	if state == "pause":
		if ev.is_action_pressed("ui_down"):
			pause_sel = (pause_sel + 1) % 8
		elif ev.is_action_pressed("ui_up"):
			pause_sel = (pause_sel + 7) % 8
		elif ev.is_action_pressed("ui_cancel") or (ev is InputEventJoypadButton and ev.pressed and ev.button_index == JOY_BUTTON_START):
			state = "play"
		elif ev.is_action_pressed("ui_accept") and not (ev is InputEventMouseButton):
			_activate_pause_selection()
		return
	if state == "options":
		if ev.is_action_pressed("ui_down"):
			opt_sel = (opt_sel + 1) % OPTIONS.size()
		elif ev.is_action_pressed("ui_up"):
			opt_sel = (opt_sel + OPTIONS.size() - 1) % OPTIONS.size()
		elif ev.is_action_pressed("ui_left"):
			opt_change(-1)
		elif ev.is_action_pressed("ui_right"):
			opt_change(1)
		elif ev.is_action_pressed("ui_accept") and not (ev is InputEventMouseButton):
			opt_activate()
		elif ev.is_action_pressed("ui_cancel"):
			state = opt_from
			if opt_from == "title":
				in_title_menu = false
		return
	if state == "controls":
		if ev.is_action_pressed("ui_cancel") or ev.is_action_pressed("ui_accept"):
			state = ctrl_from
		return
	if state == "remap":
		_remap_input(ev)
		return
	if state == "title":
		if ev.is_action_pressed("ui_down"):
			title_sel = (title_sel + 1) % title_options().size()
		elif ev.is_action_pressed("ui_up"):
			title_sel = (title_sel + title_options().size() - 1) % title_options().size()
		elif ev.is_action_pressed("ui_accept") and not (ev is InputEventMouseButton):
			_activate_title_selection()
		return
	if state == "travel":
		if ev.is_action_pressed("ui_down") or ev.is_action_pressed("move_down"):
			travel_sel = (travel_sel + 1) % travel_list.size()
		elif ev.is_action_pressed("ui_up") or ev.is_action_pressed("move_up"):
			travel_sel = (travel_sel - 1 + travel_list.size()) % travel_list.size()
		elif ev.is_action_pressed("ui_accept") and not (ev is InputEventMouseButton):
			travel_to(travel_list[travel_sel])
		elif ev.is_action_pressed("ui_cancel"):
			state = "menu"
		return
	if state == "craft":
		var nrow: int = Forge.slots(craft_tab).size() + 2
		if ev.is_action_pressed("ui_up"):
			craft_row = (craft_row + nrow - 1) % nrow
		elif ev.is_action_pressed("ui_down"):
			craft_row = (craft_row + 1) % nrow
		elif ev.is_action_pressed("ui_left"):
			craft_step(-1)
		elif ev.is_action_pressed("ui_right"):
			craft_step(1)
		elif (ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_Q) or (ev is InputEventJoypadButton and ev.pressed and ev.button_index == JOY_BUTTON_LEFT_SHOULDER):
			craft_tab = (craft_tab + Forge.TABS.size() - 1) % Forge.TABS.size()
			craft_row = mini(craft_row, Forge.slots(craft_tab).size() + 1)
		elif (ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_E) or (ev is InputEventJoypadButton and ev.pressed and ev.button_index == JOY_BUTTON_RIGHT_SHOULDER):
			craft_tab = (craft_tab + 1) % Forge.TABS.size()
			craft_row = mini(craft_row, Forge.slots(craft_tab).size() + 1)
		elif ev.is_action_pressed("ui_accept") and not (ev is InputEventMouseButton):
			# si crea solo sulla riga CREA; sulle altre righe A/INVIO scorre la scelta
			if craft_row == Forge.slots(craft_tab).size() + 1:
				craft_make()
			else:
				craft_step(1)
		elif ev.is_action_pressed("ui_cancel"):
			state = "menu"
		return
	if state == "menu":
		if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_C:
			craft_open()
			return
		if ev is InputEventJoypadButton and ev.pressed and ev.button_index == JOY_BUTTON_X:
			craft_open()
			return
		if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_T:
			open_travel()
			return
		if ev is InputEventJoypadButton and ev.pressed:
			if ev.button_index == JOY_BUTTON_Y:
				open_travel()
			elif ev.button_index == JOY_BUTTON_LEFT_SHOULDER:
				cycle_spell(0)
			elif ev.button_index == JOY_BUTTON_RIGHT_SHOULDER:
				cycle_spell(1)
			if ev.button_index in [JOY_BUTTON_Y, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
				return
		if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_Z:
			cycle_spell(0)
			return
		if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_X:
			cycle_spell(1)
			return
		if ev.is_action_pressed("ui_accept") and not (ev is InputEventMouseButton):
			try_level_up()
		elif ev.is_action_pressed("ui_cancel") or ev.is_action_pressed("interact"):
			state = "play"
	elif state == "pick":
		if ev.is_action_pressed("ui_left") or (not run_mode and ev.is_action_pressed("ui_up")):
			pick_sel = (pick_sel + picks.size() - 1) % picks.size()
			return
		if ev.is_action_pressed("ui_right") or (not run_mode and ev.is_action_pressed("ui_down")):
			pick_sel = (pick_sel + 1) % picks.size()
			return
		if ev.is_action_pressed("ui_accept") and not (ev is InputEventMouseButton):
			choose(pick_sel)
			return
		if ev.is_action_pressed("ui_cancel"):
			if not run_mode:
				state = "menu"
			return
		if ev is InputEventKey and ev.pressed and not ev.echo:
			if ev.keycode >= KEY_1 and ev.keycode <= KEY_7 and ev.keycode - KEY_1 < picks.size():
				choose(ev.keycode - KEY_1)
			elif ev.keycode == KEY_ESCAPE and not run_mode:
				state = "menu"


func nearest_enemy(pos: Vector2, max_d: float) -> Enemy:
	var best: Enemy = null
	var bd := max_d
	for e in enemies:
		var d: float = e.position.distance_to(pos)
		if d < bd:
			bd = d
			best = e
	return best


# ------------------------------------------------------------------ ciclo
func _selftest() -> void:
	tf += 1
	match tf:
		30:
			print("T world props=", props.size(), " spawns=", spawns.size(), " enemies=", enemies.size())
			_debug_build_list()
			var mission_rows := debug_list.filter(func(row): return str(row[0]).begins_with("mission_test:"))
			assert(mission_rows.size() == quest_defs.size(), "Il menu debug non include tutti gli incarichi")
			var fuori := DebugFasi.tappe_mancanti()
			assert(fuori.is_empty(), "Tappe della storia che mancano dal menu debug: " + str(fuori))
			var direct_mode_rows := debug_list.filter(func(row): return str(row[0]) == "debug_mode:temporal_clearing")
			assert(direct_mode_rows.size() == 1, "La Radura Temporale non e' avviabile direttamente dal menu debug")
			var debug_key := InputEventKey.new()
			debug_key.keycode = KEY_F2
			debug_key.pressed = true
			debug_key.ctrl_pressed = true
			debug_key.shift_pressed = true
			debug_key.alt_pressed = true
			_unhandled_input(debug_key)
			assert(state == "debug", "F2 non apre il menu debug")
			_unhandled_input(debug_key)
			assert(state == "play", "F2 non chiude il menu debug")
			state = "play"
			var return_state := state
			mission_test_return_state = state
			_mission_test_build_entries()
			mission_test_sel = 0
			state = "mission_test"
			assert(state == "mission_test", "F9 non apre il menu test missioni")
			var close_menu := InputEventAction.new()
			close_menu.action = "ui_cancel"
			close_menu.pressed = true
			_unhandled_input(close_menu)
			assert(state == return_state, "ESC non chiude il menu test missioni")
			player.position = cell_pos(SEEDS[1] + Vector2i(0, 3))
		60:
			player.position = cell_pos(SEEDS[2] + Vector2i(-3, 1))
		90:
			player.position = cell_pos(SEEDS[3] + Vector2i(0, 2))
		120:
			player.position = cell_pos(SEEDS[4] + Vector2i(0, 1))
		150:
			player.position = cell_pos(SEEDS[5] + Vector2i(4, 5))
		180:
			state = "play"
			change_area("d1")
		260:
			print("T dungeon area=", area, " rooms=", rooms.size(), " enemies=", enemies.size(), " state=", state)
			var pc: Prop = null
			for p in props:
				if p.kind == "portal":
					pc = p
			interact(pc)
		340:
			print("T back area=", area, " state=", state)
			get_tree().quit()


var t2 := 0


func _selftest2() -> void:
	t2 += 1
	match t2:
		10:
			var kinds := {}
			for p in props:
				kinds[p.kind] = kinds.get(p.kind, 0) + 1
			print("T2 props ", kinds)
		20:
			player.souls = 2000
			for p in props:
				if p.kind == "npc" and p.npc_id == "becchino":
					for i in 4:
						talk(p)
			print("T2 npc rk=", player.rk, " souls=", player.souls)
		30:
			for p in props:
				if p.kind == "page":
					player.position = p.position
					break
		40:
			print("T2 pagine=", pages_found)
		50:
			var fires: Array = []
			for p in props:
				if p.kind == "bonfire":
					fires.append(p)
			rest(fires[1])
			state = "play"
			print("T2 falo accesi=", persist["fires"].size())
		60:
			state = "menu"
			open_travel()
			print("T2 viaggio state=", state, " voci=", travel_list.size())
			state = "play"
			travel_to(travel_list[1])
		120:
			print("T2 dopo viaggio state=", state, " area=", area)
			change_area("d4")
		200:
			print("T2 area=", area, " boss=", boss_kind, " nemici=", enemies.size())
			for e in enemies.duplicate():
				if e.is_boss:
					enemy_died(e)
		210:
			print("T2 dopo boss rk=", player.rk, " msg=", msg)
			get_tree().quit()


var t3 := 0


func _selftest3() -> void:
	t3 += 1
	match t3:
		10:
			var kinds := {}
			var champs := 0
			for s in spawns:
				kinds[s["k"]] = kinds.get(s["k"], 0) + 1
			for e in enemies:
				if e.champ:
					champs += 1
			print("T3 tipi=", kinds.size(), " campioni=", champs, " ", kinds)
		20:
			player.max_hp = 99999.0
			player.hp = 99999.0
			var all := ["knight_fallen", "reaper", "summoner", "abomination", "frost_mage", "berserker", "plague_doc",
				"zombie", "skel_archer", "rat", "imp", "wisp", "toad", "wolf", "crow"]
			for i in all.size():
				var e: Enemy = spawn_enemy(all[i], player.position + Vector2.from_angle(i * 0.42) * 60.0, 1.0)
				e.awake = true
			print("T3 spawnati ", enemies.size())
		150:
			print("T3 hazard attivi=", fx.get_children().size(), " hp=", int(player.hp))
		200:
			player.lv = 7
			player.rk = {"vigor": 2, "forza": 1}
			player.souls = 123
			persist["play_t"] = 100.0
			testing = false
			save_game()
			var d := load_save()
			print("T3 salvato lv=", d["player"]["lv"], " seed=", d["seed"], " fires=", d["persist"]["fires"].size())
			player.lv = 1
			player.rk = {}
			player.attr = {}
			player.armor = {}
			player.brews = {}
			start_game(d)
			print("T3 ricaricato lv=", player.lv, " rk=", player.rk, " souls=", player.souls, " area=", area)
			testing = true
		230:
			new_cycle()
			print("T3 ciclo=", cycle, " lv=", player.lv, " stato=", state, " nemici=", enemies.size())
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
			get_tree().quit()


var t4 := 0
var t4ms := 0


func _selftest4() -> void:
	t4 += 1
	match t4:
		10:
			for id in class_ids:
				player.set_class(id)
				print("T4 classe ", id, " arma=", Rpg.wname(player.weapon()), " spell=", player.spells, " hp=", int(player.max_hp), " mana=", int(player.max_mana))
			player.set_class("negromante")
			player.max_hp = 99999.0
			player.hp = 99999.0
			player.mana = 999.0
			player.max_mana = 999.0
		20:
			for i in 8:
				var e: Enemy = spawn_enemy("skeleton", player.position + Vector2.from_angle(i * 0.8) * 40.0, 1.0)
				e.awake = true
			for id in Rpg.SPELLS.keys():
				player.known.append(id)
				player.spells[0] = id
				player.spell_cd[0] = 0.0
				player.cast(0)
			print("T4 magie lanciate, nemici=", enemies.size(), " mana=", int(player.mana))
		60:
			drop_loot(player.position + Vector2(0, 14), Rpg.make_weapon(3, "greatsword"))
			drop_loot(player.position + Vector2(8, 14), {"k": "tome", "s": "gelo"})
		70:
			var n := 0
			for p in props.duplicate():
				if p.kind == "loot":
					take_item(p)
					n += 1
			print("T4 loot presi=", n, " slots=", player.wslots, " known=", player.known.size())
			player.wcur = 0
			Input.action_press("swap")
		75:
			Input.action_release("swap")
			player.fire(player.weapon(), Rpg.FAM[player.weapon()["f"]], true)
			print("T4 arma attuale=", Rpg.wname(player.weapon()), " desc=", Rpg.wdesc(player.weapon()))
		80:
			var door: Prop = null
			for p in props:
				if p.kind == "door":
					door = p
					if p.dest.begins_with("int|chapel") or p.dest.begins_with("int|smithy"):
						break
			print("T4 porta ", door.dest if door != null else "nessuna")
			player.position = door.position + Vector2(0, 8)
			state = "play"
			t4ms = Time.get_ticks_msec()
			interact(door)
		160:
			print("T4 interno area=", area, " stanze=", rooms.size(), " nemici=", enemies.size(), " props=", props.size(), " state=", state)
			var kinds := {}
			for p in props:
				kinds[p.kind] = kinds.get(p.kind, 0) + 1
			print("T4 interno props ", kinds)
		170:
			t4ms = Time.get_ticks_msec()
			state = "play"
			interact(props.filter(func(p): return p.kind == "exit")[0])
		260:
			print("T4 uscito area=", area, " state=", state)
			get_tree().quit()


var t5 := 0


func _selftest5() -> void:
	t5 += 1
	if t5 == 10:
		var dests: Array = []
		for p in props:
			if p.kind == "door":
				dests.append(p.dest)
		var worst := 1.0
		var ok := 0
		for d in dests:
			build_area(d)
			var r := interior_ratio()
			worst = minf(worst, r)
			if r >= 0.98:
				ok += 1
		print("T5 interni=", dests.size(), " raggiungibili>=98%=", ok, " peggiore=", snappedf(worst, 0.01))
		get_tree().quit()


var t6 := 0


func _selftest6() -> void:
	t6 += 1
	if t6 == 10:
		player.souls = 9999
		player.rk = {"vigor": 2, "forza": 1, "mente": 1}
		for p in props:
			if p.kind == "bonfire":
				rest(p)
				break
	if t6 == 40:
		try_level_up()
	if t6 == 70:
		get_tree().quit()


var t7 := 0


func _selftest7() -> void:
	t7 += 1
	match t7:
		10:
			print("T7 ingressi=", doors.size())
			var d: Dictionary = doors[3]
			player.position = (d["pos"] as Vector2) + Vector2(0, 6)
		70:
			print("T7 dopo contatto area=", area, " state=", state)
			player.position = cell_pos(exit_cell) + Vector2(0, 2)
		150:
			print("T7 dopo uscita area=", area, " state=", state)
		230:
			print("T7 ancora fuori area=", area)
			get_tree().quit()


var t8 := 0


func _selftest8() -> void:
	t8 += 1
	if t8 == 10:
		var dests: Array = []
		for d in doors:
			dests.append(d["dest"])
		var worst := 1.0
		var ok := 0
		var furn_n := 0
		for dn in dests:
			build_area(dn)
			var rr := interior_ratio()
			worst = minf(worst, rr)
			furn_n += furn.size()
			if rr >= 0.98:
				ok += 1
		print("T8 pad: sinistra=", InputMap.action_get_events("move_left").size(), " attacco=", InputMap.action_get_events("attack").size(), " pesante=", InputMap.action_get_events("heavy").size(), " rotola=", InputMap.action_get_events("dash").size(), " magia2=", InputMap.action_get_events("spell2").size())
		print("T8 interni=", dests.size(), " ok=", ok, " peggiore=", snappedf(worst, 0.01), " mobili medi=", furn_n / maxi(1, dests.size()))
		var tipi := {}
		for dn in dests:
			var tp: String = str(dn).split("|")[1]
			tipi[tp] = tipi.get(tp, 0) + 1
		print("T8 tipi ", tipi)
		var pick: String = ""
		for dn in dests:
			if str(dn).begins_with("int|house") and pick == "":
				pick = dn
		build_area(pick)
		player.position = cell_pos(exit_cell) + Vector2(0, -20)
	if t8 == 40:
		get_tree().quit()


var pf_nofog := false
var tpf := 0
var pf_t0 := 0
var pf_lights: Array = []
var pf_parts: Array = []


func _set_cfg(lights_on: bool, parts_on: bool, ground_on: bool) -> void:
	for l in pf_lights:
		if is_instance_valid(l) and l != player.light:
			l.visible = lights_on
	for p in pf_parts:
		if is_instance_valid(p):
			p.visible = parts_on
			p.emitting = parts_on


func _perf() -> void:
	tpf += 1
	if tpf == 1:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
		pf_lights = get_tree().root.find_children("*", "PointLight2D", true, false)
		pf_parts = get_tree().root.find_children("*", "CPUParticles2D", true, false)
		print("PERF luci=", pf_lights.size(), " particelle=", pf_parts.size(), " nodi=", get_tree().get_node_count(), " nemici=", enemies.size())
	var phases := [
		["villaggio", 0, true, true, true],
		["foresta", 2, true, true, true],
		["cattedrale", 4, true, true, true],
		["forge (magma)", 6, true, true, true],
		["palude", 3, true, true, true],
		["vetta", 5, true, true, true],
	]
	var seg := 150
	var idx_p := (tpf - 1) / seg
	var local := (tpf - 1) % seg
	if idx_p >= phases.size():
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--perfdiag"):
		phases = [["base", 0, true, true, true], ["senza luci", 0, false, true, true], ["senza particelle", 0, true, false, true],
			["senza terreno", 0, true, true, false], ["senza nebbia", 0, true, true, true], ["tutto spento", 0, false, false, false]]
	var ph: Array = phases[idx_p] if idx_p < phases.size() else phases[0]
	pf_nofog = str(ph[0]) == "senza nebbia" or str(ph[0]) == "tutto spento"
	if local == 0:
		_set_cfg(ph[2], ph[3], ph[4])
		pf_t0 = 0
		player.position = cell_pos(SEEDS[int(ph[1])] + Vector2i(0, 3))
		player.cam.reset_smoothing()
	if local == 40:
		pf_t0 = Time.get_ticks_usec()
	if local == seg - 1 and pf_t0 > 0:
		var ms := (Time.get_ticks_usec() - pf_t0) / 1000.0 / float(seg - 40)
		print("PERF ", ph[0], ": ", snappedf(ms, 0.01), " ms/frame = ", int(1000.0 / maxf(ms, 0.01)), " fps  drawcalls=", int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), " process=", snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.01), "ms")


var tsp := 0
var sp_last := 0
var sp_times: Array = []


func _spike() -> void:
	tsp += 1
	var now := Time.get_ticks_usec()
	if tsp == 1:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
		player.max_hp = 99999.0
		player.hp = 99999.0
		player.mana = 9999.0
		player.max_mana = 9999.0
		player.position = cell_pos(SEEDS[4] + Vector2i(0, 3))
		player.cam.reset_smoothing()
	if tsp == 30:
		for i in 14:
			var kinds := ["skeleton", "ghoul", "bat", "wraith", "reaper", "summoner", "knight_fallen"]
			var e: Enemy = spawn_enemy(kinds[i % kinds.size()], player.position + Vector2.from_angle(i * 0.45) * 55.0, 1.0)
			e.awake = true
			e.set_process(true)
	if tsp > 30 and tsp % 15 == 0:
		player.spells = ["nova", "fulmine"]
		player.spell_cd = [0.0, 0.0, 0.0]
		player.cast(tsp / 15 % 2)
	if tsp > 30 and tsp % 7 == 0:
		player.atk_cd = 0.0
		player.st = player.max_st
		player.attack()
	if sp_last > 0 and tsp > 10:
		sp_times.append((now - sp_last) / 1000.0)
	sp_last = now
	if tsp == 60 or tsp == 160 or tsp == 260 or tsp == 360 or tsp == 460:
		sp_times.clear()
		sp_last = 0
		if tsp == 160:
			hud.visible = false
		if tsp == 260:
			hud.visible = true
			for en in enemies:
				en.set_process(false)
		if tsp == 360:
			for en in enemies:
				if en.awake:
					en.set_process(true)
			for l in get_tree().root.find_children("*", "PointLight2D", true, false):
				if l != player.light:
					l.visible = false
		if tsp == 460:
			for l in get_tree().root.find_children("*", "PointLight2D", true, false):
				l.visible = true
			hud.visible = false
			for en in enemies:
				en.set_process(false)
	if tsp in [159, 259, 359, 459, 559]:
		sp_times.sort()
		var n2 := sp_times.size()
		var sum2 := 0.0
		for v in sp_times:
			sum2 += v
		print("SPIKE cfg@", tsp, " medio=", snappedf(sum2 / n2, 0.01), " p95=", snappedf(sp_times[int(n2 * 0.95)], 0.01), " max=", snappedf(sp_times[n2 - 1], 0.01))
	if tsp == 560:
		get_tree().quit()
	if tsp == 400000:
		sp_times.sort()
		var n := sp_times.size()
		var sum := 0.0
		for v in sp_times:
			sum += v
		print("SPIKE frame medio=", snappedf(sum / n, 0.01), "ms  p95=", snappedf(sp_times[int(n * 0.95)], 0.01), "ms  p99=", snappedf(sp_times[int(n * 0.99)], 0.01), "ms  max=", snappedf(sp_times[n - 1], 0.01), "ms  nemici=", enemies.size(), " fx=", fx.get_child_count())
		var t0 := Time.get_ticks_msec()
		spawn_all()
		print("SPIKE spawn_all (riposo al falo) ms=", Time.get_ticks_msec() - t0)
		get_tree().quit()


var tsc := 0


func _scale_test() -> void:
	tsc += 1
	if tsc == 5:
		for lvl in [1, 3, 6, 10, 15, 25, 40]:
			player.lv = lvl
			player.apply_stats()
			var e: Enemy = spawn_enemy("skeleton", player.position + Vector2(200, 0), 1.0)
			var g: Enemy = spawn_enemy("ghoul", player.position + Vector2(220, 0), 1.0)
			print("SCALA lv", lvl, ": giocatore vita=", int(player.max_hp), " danno=", snappedf(player.dmg(), 0.1), "  scheletro vita=", int(e.hp), " danno=", snappedf(e.dmg, 0.1), "  ghoul danno=", snappedf(g.dmg, 0.1), " colpi per ucciderlo=", ceili(e.hp / player.dmg()), " colpi che reggi=", int(player.max_hp / e.dmg))
		get_tree().quit()


var tmn := 0


func _menus_test() -> void:
	tmn += 1
	match tmn:
		10:
			state = "pause"
		30:
			opt_from = "pause"
			state = "options"
			opt_sel = 1
		45:
			opt_sel = 1
			opt_change(-1)
			opt_sel = 5
			opt_change(1)
			opt_sel = 4
			opt_change(1)
			print("MENU impostazioni dopo modifiche: ", settings)
		60:
			ctrl_from = "options"
			state = "controls"
		80:
			opt_from = "title"
			in_title_menu = true
			state = "options"
		100:
			title_save = {}
			in_title_menu = false
			state = "title"
		120:
			get_tree().quit()


var tz := 0
var tz_souls := 0


func _zoom_test() -> void:
	tz += 1
	match tz:
		5:
			player.lv = 10
			player.apply_stats()
			player.max_hp = 99999.0
			player.hp = 99999.0
			player.position = cell_pos(SEEDS[2] + Vector2i(0, 4))
			player.cam.reset_smoothing()
			tz_souls = player.souls
			player.cycle_zoom()
			print("Z orda: zmode=", player.zmode, " focus=", int(player.focus))
		200:
			var h := 0
			for e in enemies:
				if e.horde:
					h += 1
			print("Z dopo 6s: orda viva=", h, " nemici tot=", enemies.size(), " istanti guadagnate=", player.souls - tz_souls, " kills=", player.kills, " focus=", int(player.focus))
		205:
			player.cycle_zoom()
			print("Z tattica: zmode=", player.zmode, " alleati=", allies.size())
		215:
			order_rally(player.position + Vector2(90, 0))
		330:
			var near := 0
			for a in allies:
				if a.position.distance_to(player.position + Vector2(90, 0)) < 70.0:
					near += 1
			print("Z ordine: alleati vicini al punto=", near, "/", allies.size(), " nemici=", enemies.size())
		335:
			player.cycle_zoom()
			var h2 := 0
			for e in enemies:
				if e.horde:
					h2 += 1
			print("Z ritorno: zmode=", player.zmode, " orda=", h2, " alleati=", allies.size())
		360:
			get_tree().quit()


var tpad := 0


func _pad_test() -> void:
	tpad += 1
	var items := [
		["attack", "b", JOY_BUTTON_RIGHT_SHOULDER], ["dash", "b", JOY_BUTTON_B], ["flask", "b", JOY_BUTTON_X],
		["swap", "b", JOY_BUTTON_BACK], ["summon", "b", JOY_BUTTON_Y], ["view", "b", JOY_BUTTON_LEFT_STICK], ["spell1", "b", JOY_BUTTON_LEFT_SHOULDER], ["interact", "b", JOY_BUTTON_A],
		["zoom", "b", JOY_BUTTON_DPAD_DOWN], ["item_next", "b", JOY_BUTTON_DPAD_LEFT], ["item_use", "b", JOY_BUTTON_DPAD_RIGHT], ["lock", "b", JOY_BUTTON_RIGHT_STICK], ["restart", "b", JOY_BUTTON_START],
		["heavy", "a", JOY_AXIS_TRIGGER_RIGHT], ["parry", "a", JOY_AXIS_TRIGGER_LEFT], ["spell2", "b", JOY_BUTTON_DPAD_UP],
		["move_left", "a", JOY_AXIS_LEFT_X], ["move_up", "a", JOY_AXIS_LEFT_Y],
		["ui_accept", "b", JOY_BUTTON_A], ["ui_cancel", "b", JOY_BUTTON_B], ["ui_down", "b", JOY_BUTTON_DPAD_DOWN],
		["move_right", "b", JOY_BUTTON_DPAD_RIGHT],
	]
	var step := 6
	var k := (tpad - 1) / step
	var local := (tpad - 1) % step
	if k < items.size():
		var it: Array = items[k]
		var neg: bool = it[0] in ["move_left", "move_up"]
		if local == 1:
			if it[1] == "b":
				var e := InputEventJoypadButton.new()
				e.device = 2
				e.button_index = it[2]
				e.pressed = true
				Input.parse_input_event(e)
			else:
				var m := InputEventJoypadMotion.new()
				m.device = 2
				m.axis = it[2]
				m.axis_value = -1.0 if neg else 1.0
				Input.parse_input_event(m)
		elif local == 3:
			print("PAD ", it[0], " -> ", Input.is_action_pressed(it[0]))
		elif local == 4:
			if it[1] == "b":
				var r := InputEventJoypadButton.new()
				r.device = 2
				r.button_index = it[2]
				r.pressed = false
				Input.parse_input_event(r)
			else:
				var m2 := InputEventJoypadMotion.new()
				m2.device = 2
				m2.axis = it[2]
				m2.axis_value = 0.0
				Input.parse_input_event(m2)
	if tpad == 6 * items.size() + 4:
		get_tree().quit()


var tpg := 0
var pg_p0 := Vector2.ZERO


func _pg_btn(idx: int, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = 1
	e.button_index = idx
	e.pressed = down
	Input.parse_input_event(e)


func _pg_axis(ax: int, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = 1
	e.axis = ax
	e.axis_value = v
	Input.parse_input_event(e)


func _padgame() -> void:
	tpg += 1
	match tpg:
		5:
			pg_p0 = player.position
			_pg_axis(JOY_AXIS_LEFT_X, 1.0)
		30:
			print("PG stick destro: spostamento x=", snappedf(player.position.x - pg_p0.x, 0.1), " state=", state)
			_pg_axis(JOY_AXIS_LEFT_X, 0.0)
		35:
			player.st = player.max_st
			_pg_btn(JOY_BUTTON_RIGHT_SHOULDER, true)
		38:
			print("PG RB: atk_t=", snappedf(player.atk_t, 0.01), " atk_cd=", snappedf(player.atk_cd, 0.01), " stamina=", int(player.st))
			_pg_btn(JOY_BUTTON_RIGHT_SHOULDER, false)
		60:
			_pg_btn(JOY_BUTTON_B, true)
		62:
			print("PG B rotolata: dash_t=", snappedf(player.dash_t, 0.01))
			_pg_btn(JOY_BUTTON_B, false)
		90:
			player.mana = player.max_mana
			_pg_btn(JOY_BUTTON_LEFT_SHOULDER, true)
		92:
			print("PG LB magia1: mana=", int(player.mana), "/", int(player.max_mana), " cd=", snappedf(player.spell_cd[0], 0.1))
			_pg_btn(JOY_BUTTON_LEFT_SHOULDER, false)
		120:
			player.st = player.max_st
			_pg_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
		124:
			print("PG RT pesante: heavy_t=", snappedf(player.heavy_t, 0.01), " stamina=", int(player.st))
			_pg_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
		160:
			player.hp = 50.0
			_pg_btn(JOY_BUTTON_X, true)
		162:
			print("PG X fiala: drink_t=", snappedf(player.drink_t, 0.01))
			_pg_btn(JOY_BUTTON_X, false)
		200:
			_pg_btn(JOY_BUTTON_START, true)
		202:
			print("PG Start: state=", state)
			_pg_btn(JOY_BUTTON_START, false)
		210:
			_pg_btn(JOY_BUTTON_B, true)
		212:
			print("PG B in pausa: state=", state)
			_pg_btn(JOY_BUTTON_B, false)
		230:
			for pr in props:
				if pr.kind == "bonfire":
					player.position = pr.position + Vector2(0, 12)
					break
		250:
			_pg_btn(JOY_BUTTON_A, true)
		252:
			print("PG A al falo: state=", state, " prompt=", prompt)
			_pg_btn(JOY_BUTTON_A, false)
		260:
			_pg_btn(JOY_BUTTON_B, true)
		262:
			print("PG B nel menu falo: state=", state)
			_pg_btn(JOY_BUTTON_B, false)
		280:
			get_tree().quit()


var tgt_n := 0


func near_seen(seen: Dictionary, c: Vector2i) -> bool:
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			if seen.has(c + Vector2i(dx, dy)):
				return true
	return false


func _gatetest() -> void:
	tgt_n += 1
	if tgt_n != 3:
		return
	var open_ids: Array = []
	for step in 4:
		var seen := {}
		var q: Array[Vector2i] = [SEEDS[0] + Vector2i(0, 4)]
		seen[SEEDS[0] + Vector2i(0, 4)] = true
		var qi := 0
		while qi < q.size():
			var c: Vector2i = q[qi]
			qi += 1
			for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nc: Vector2i = c + dv
				if inb(nc) and is_floor(nc) and not block.has(nc) and not seen.has(nc):
					seen[nc] = true
					q.append(nc)
		var res := ""
		for k in ENTR.keys():
			res += "%s=%s " % [k, "SI" if near_seen(seen, ENTR[k]) else "no"]
		for si in SEEDS.size():
			res += "R%d=%s " % [si, "SI" if near_seen(seen, SEEDS[si]) else "no"]
		print("GATETEST aperti=", open_ids, " -> ", res)
		if step == GATE_DEF.size() and OS.get_cmdline_user_args().has("--roaddebug"):
			print("GATE DEBUG cimitero ", SEEDS[1], ": S centro, = strada, o raggiunto, # ostacolo")
			for gy in range(-10, 12):
				var line := ""
				for gx in range(-12, 13):
					var c: Vector2i = SEEDS[1] + Vector2i(gx, gy)
					var marker := "o" if seen.has(c) else "."
					if road[idx(c)] == 1:
						marker = "="
					if not is_floor(c):
						marker = "~"
					if block.has(c):
						marker = "#"
					if c == SEEDS[1]:
						marker = "X" if block.has(c) else "S"
					line += marker
				print("GATE DEBUG y=", gy, " ", line)
			for pr in props:
				if absi(pr.cell.x - SEEDS[1].x) <= 3 and pr.cell.y >= SEEDS[1].y + 5 and pr.cell.y <= SEEDS[1].y + 10 and block.has(pr.cell):
					print("GATE DEBUG ostacolo=", pr.kind, " cella=", pr.cell)
		if step < GATE_DEF.size():
			var gid: String = GATE_DEF[step]["id"]
			open_ids.append(gid)
			for pr in props:
				if pr.kind == "gate_top" and pr.dest == gid:
					for cc in pr.item["cells"]:
						block.erase(cc)
	get_tree().quit()


var tgs := 0
var ai_stats := {}
var ai_hp := 0.0
var ai_base := Vector2.ZERO
var run_test_base := Vector2.ZERO
var temporal_clearing_test_results: Dictionary = {}
var ufo_movie_step := 0
var ufo_movie_f := 0
var ufo_movie_wait := 0


func _anni80_sign_name(sk: W3DSkin, key: String) -> String:
	return str(W3DEighties.SIGNS[int(sk.era80.slots[key]["n"])][0])


## prova della mira in prima persona nella radura (user://ufofps_*.png): scritta, F7, colpi mancati e a segno, vittoria
var fps_step := 0
var fps_wait := 0
var fps_log: Dictionary = {}
var fps_curve0 := 0.0


func _fps_shot_png(tag: String) -> void:
	get_viewport().get_texture().get_image().save_png("user://ufofps_%s.png" % tag)


func _fps_parrow(sk: W3DSkin, up_angle: float) -> void:
	sk.fpv_pitch = up_angle
	sk.cam.rotation = Vector3(up_angle, sk.fpv_yaw, 0.0)
	spawn_parrow(player.position + Vector2(0, -6), Vector2(-sin(sk.fpv_yaw), -cos(sk.fpv_yaw)), 230.0, 5.0, 0.9, 0, Color(0.7, 0.4, 1.0), {}, 0.0, true, true)


func _fps_parrows() -> Array:
	return fx.get_children().filter(func(n): return n is PArrow and not n.is_queued_for_deletion())


## punta dove l'ufo sara' quando il colpo ci arriva
func _fps_aim(sk: W3DSkin, error: Vector3) -> void:
	var eye := sk.cam.position
	var speed := float(TEMPORAL_SHOT_SPEED[side_scroll_weapon_family])
	var now_off: Vector3 = W3DSkin.ufo_flight_offset(side_scroll_flight_phase) * side_scroll_flight
	var base := side_scroll_ufo.position - now_off
	var lead := 0.3
	var target := side_scroll_ufo.position
	for i in 5:
		var ph := side_scroll_flight_phase + lead * (1.0 + 0.055 * side_scroll_ufo_hits)
		target = base + W3DSkin.ufo_flight_offset(ph) * side_scroll_flight
		lead = eye.distance_to(target) / speed
	var d := target + error - eye
	sk.fpv_yaw = atan2(-d.x, -d.z)
	sk.fpv_pitch = atan2(d.y, Vector2(d.x, d.z).length())
	sk.cam.rotation = Vector3(sk.fpv_pitch, sk.fpv_yaw, 0.0)      # subito: lo sparo legge la camera


var tuto_f := 0


func _tutorial_shot(tag: String) -> void:
	get_viewport().get_texture().get_image().save_png("user://tuto_%s.png" % tag)


## prova (--tutotest): i suggerimenti compaiono senza fermare il gioco, seguono il dispositivo, spariscono
## quando si fa l'azione; L3 inerte; lancio del Cronotone a tempo fermo (user://tuto_*.png)
func _tutorial_test() -> void:
	tuto_f += 1
	if player != null:
		player.hp = player.max_hp
		player.inv = 1.0
	if area == "d0" and tuto_f > 5:
		for e in enemies:
			e.awake = false
	match tuto_f:
		5:
			_do_change("d0")
			state = "play"
		200:
			var covered := {"move": ["move_up", "move_down", "move_left", "move_right"], "spell": ["spell1", "spell2"],
				"item": ["item_next", "item_use"], "camera": ["camera_zoom"]}
			var have := {"summon": true, "view": true}
			for id in Tutorial.BASE + Tutorial.OUT:
				for act_name in covered.get(id, [id]):
					have[act_name] = true
				assert(str(Tutorial.tip(self, id)[1]) != "")
			var missing := Keybinds.ACTIONS.filter(func(x): return not have.has(x[0]))
			print("TUTO comandi senza suggerimento=", missing.map(func(x): return x[0]))
			_tutorial_shot("cella_tasti")
			print("TUTO cella stato=", state, " suggerimento=", Tutorial.cur)
			use_pad = true
		215:
			_tutorial_shot("cella_pad")
			Input.action_press("move_right")
		320:
			Input.action_release("move_right")
		380:
			print("TUTO movimento fatto=", persist["tuto"].has("move"), " visti=", persist["tuto"].keys())
			print("TUTO in cella niente prima persona=", not persist["tuto"].has("view") and Tutorial.cur != "view")
			persist["bosses"]["boss_jailer"] = true
			_do_change("world")
			state = "play"
		395:
			for e in enemies.duplicate():
				enemies.erase(e)
				e.queue_free()
			Tutorial.cur = ""
			Tutorial.gap_t = 0.0
		700:
			use_pad = true
		712:
			_tutorial_shot("fuori_pad")
			print("TUTO fuori stato=", state, " suggerimento=", Tutorial.cur)
			var l3 := InputEventJoypadButton.new()
			l3.button_index = JOY_BUTTON_LEFT_STICK
			l3.pressed = true
			Input.parse_input_event(l3)
		730:
			_tutorial_shot("fuori_fatto")
			print("TUTO L3 non cambia visuale=", not (skin as W3DSkin).fpv, " cursore nascosto=", Input.mouse_mode == Input.MOUSE_MODE_HIDDEN)
			use_pad = true
			Story.flags(self)[Story.SING] = 1
		790:
			_tutorial_shot("powerup_pad")
			Story.power_up(self)
		800:
			player.chrono = Chrono.MAX_E
			run_mode = true      # l apparecchio in mano
			summon()
		1500:
			_tutorial_shot("lancio")
			print("TUTO tempo fermo=", Engine.time_scale < 0.01 and is_instance_valid(active_chrono_bubble))
			var y := InputEventJoypadButton.new()
			y.button_index = JOY_BUTTON_Y
			y.pressed = true
			Input.parse_input_event(y)
		1504:
			print("TUTO lanciato=", is_instance_valid(active_chrono_bubble) and active_chrono_bubble.thrown, " tempo=", Engine.time_scale)
			get_tree().quit()


var uf_f := 0
var uf_step := 0
var uf_wait := 0
var uf_log: Dictionary = {}
var uf_start := Vector2.ZERO
var uf_house: Dictionary = {}


func _uf_shot(tag: String) -> void:
	get_viewport().get_texture().get_image().save_png("user://volo_%s.png" % tag)


func _uf_pad(button: int, pressed: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = pressed
	Input.parse_input_event(e)


## prova (--ufoflight): volo, case del villaggio bombardate e colpite col laser, mostri, riavvolgimento, uscita
## che rimette tutto com'era (user://volo_*.png)
func _ufo_flight_test() -> void:
	uf_f += 1
	if uf_f == 5:
		persist["bosses"]["boss_jailer"] = true
		if area != "world":
			_do_change("world")
		state = "play"
		player.position = cell_pos(free_near(SEEDS[0] + Vector2i(0, 5)))
		ensure_area(player.position, 2)
		player.cam.reset_smoothing()
	if uf_f < 150 or uf_f < uf_wait or player == null:
		return
	var sk := skin as W3DSkin
	match uf_step:
		0:
			state = "play"
			uf_start = player.position
			uf_log["gettoni_prima"] = [player.souls, player.kills, enemies.size()]
			uf_log["vita_prima"] = snappedf(player.hp, 0.1)
			_debug_build_list()
			uf_log["voci_debug"] = debug_list.filter(func(x): return str(x[0]).begins_with("debug_mode:ufo_flight")).size()
			_debug_activate_mode("ufo_flight")
			uf_wait = uf_f + 150
			uf_step = 1
		1:
			uf_log["volo_avviato"] = ufo != null and not player.visible
			uf_log["senza_apparecchio"] = ufo != null and (not ufo.has_device or Story.has_chrono(self))
			_uf_shot("1_partenza")
			Input.action_press("move_right")
			uf_wait = uf_f + 90
			uf_step = 2
		2:
			Input.action_release("move_right")
			uf_log["si_muove"] = player.position.x > uf_start.x + 100.0
			ufo.at = uf_start / 16.0
			ufo.vel = Vector2.ZERO
			uf_wait = uf_f + 100
			uf_step = 3
		3:
			var found: Array = ufo.targets_near(ufo.at, 40.0).filter(func(t): return t["kind"] == "house")
			found.sort_custom(func(a, b): return (a["p"] as Vector2).distance_to(ufo.at) < (b["p"] as Vector2).distance_to(ufo.at))
			uf_log["case_trovate"] = found.size()
			uf_log["case_di_mappa"] = found.filter(func(t): return t.has("cell")).size()
			if found.is_empty():
				print("VOLO ", uf_log)
				get_tree().quit()
				return
			uf_house = found[0]
			ufo.at = (uf_house["p"] as Vector2) + Vector2(0, -8)
			ufo.aim = Vector2(0, 8)
			use_pad = true
			uf_wait = uf_f + 80
			uf_step = 4
		4:
			_uf_shot("2_mirino_su_casa")
			use_pad = true
			Input.action_press("heavy")
			uf_wait = uf_f + 25
			uf_step = 5
		5:
			_uf_shot("3_laser")
			uf_log["laser_scalda"] = ufo.heat > 0.05
			uf_wait = uf_f + 120
			uf_step = 6
		6:
			Input.action_release("heavy")
			uf_log["casa_distrutta"] = ufo.gone.has(uf_house["id"])
			uf_wait = uf_f + 60
			uf_step = 7
		7:
			_uf_shot("4_macerie")
			use_pad = true
			Input.action_press("attack")
			ufo.aim = Vector2(9, 2)
			uf_wait = uf_f + 34
			uf_step = 8
		8:
			_uf_shot("5_bombe")
			uf_wait = uf_f + 60
			uf_step = 9
		9:
			Input.action_release("attack")
			uf_wait = uf_f + 90
			uf_step = 10
		10:
			_uf_shot("6_dopo_bombe")
			uf_log["edifici"] = ufo.count_buildings
			# un mostro al centro del mirino
			var foe := spawn_enemy("goblin", (ufo.aim_point()) * 16.0, 1.0)
			uf_log["_foe"] = foe
			ufo._hit(ufo.aim_point(), 3.0, 9999.0, 0.0)
			uf_log["mostro_abbattuto"] = not enemies.has(foe) and not foe.is_inside_tree()
			uf_log["_before"] = [ufo.count_buildings, ufo.count_monsters]
			uf_wait = uf_f + 20
			uf_step = 11
		11:      # senza apparecchio non si torna indietro; con l'apparecchio si'
			var had: bool = ufo.has_device
			ufo.has_device = false
			var t0: float = ufo.clock
			Input.action_press("flask")
			uf_log["_t0"] = t0
			uf_log["_had"] = had
			uf_wait = uf_f + 30
			uf_step = 12
		12:
			uf_log["senza_non_riavvolge"] = ufo.clock > float(uf_log["_t0"])
			ufo.has_device = true
			uf_wait = uf_f + 150
			uf_step = 13
		13:
			_uf_shot("7_riavvolgi")
			uf_wait = uf_f + 150
			uf_step = 14
		14:
			Input.action_release("flask")
			var before: Array = uf_log["_before"]
			uf_log["riavvolto_mostri"] = ufo.count_monsters < int(before[1])
			uf_log["riavvolto_edifici"] = [before[0], ufo.count_buildings]
			var foe2 = uf_log["_foe"]
			uf_log["mostro_tornato"] = is_instance_valid(foe2) and enemies.has(foe2)
			uf_wait = uf_f + 60
			uf_step = 15
		15:
			_uf_shot("8_dopo_riavvolgi")
			var left_houses: Array = ufo.targets_near(ufo.at, 25.0).filter(func(t): return t["kind"] == "house")
			for t in left_houses:
				ufo._break(t)
			uf_log["_ids"] = ufo.gone.keys()
			uf_log["distrutte_prima_di_uscire"] = ufo.count_buildings
			uf_wait = uf_f + 90
			uf_step = 16
		16:
			_uf_shot("9_villaggio_distrutto")
			uf_log["fps"] = Engine.get_frames_per_second()
			var esc := InputEventKey.new()
			esc.keycode = KEY_ESCAPE
			esc.pressed = true
			Input.parse_input_event(esc)
			uf_wait = uf_f + 5
			uf_step = 17
		17:
			uf_log["uscito"] = ufo == null and player.visible and player.is_processing()
			uf_log["eroe_al_suo_posto"] = player.position.distance_to(uf_start) < 20.0
			uf_log["niente_macerie"] = sk.ufo_rubble.is_empty() and sk.ufo_gone_cells.is_empty()
			uf_log["anime_uccisioni_invariate"] = [player.souls, player.kills]
			var near_foes := 0
			for en in enemies:
				if is_instance_valid(en) and en.position.distance_to(player.position) < 40.0:
					near_foes += 1
			uf_log["vita_all_uscita"] = [snappedf(player.hp, 0.1), snappedf(player.max_hp, 0.1)]
			uf_log["mostri_addosso"] = near_foes
			_uf_shot("10_dopo_uscita")
			for key_name in uf_log.keys():
				if str(key_name).begins_with("_"):
					uf_log.erase(key_name)
			print("VOLO ", uf_log)
			get_tree().quit()


## prova (--ufodestroy): in volo il laser, col suo comando, abbatte mostri veri; si distrugge un oggetto di ogni genere
## di scenario in varie zone (geometria e ostacoli spariscono) e all'uscita ogni blocco torna identico
var ud_f := 0
var ud_step := 0
var ud_wait := 0
var ud_log: Dictionary = {}
var ud_spots: Array = []
var ud_spot := 0
var ud_foes: Array = []
var ud_foe := 0
var ud_before: Dictionary = {}
var ud_orig: Dictionary = {}
var ud_kinds: Dictionary = {}
var ud_broken: Array = []


func _ud_size(sk: W3DSkin, k: Vector2i) -> Array:
	var verts := 0
	if (sk.chunks[k] as Dictionary).has("vivo"):      # le facce tolte da W3DVivo restano nella mesh, schiacciate
		var cnt: PackedByteArray = sk.chunks[k]["vivo"]["cnt"]
		verts -= (cnt.size() - cnt.count(0)) * 3
	for n in (sk.chunks[k]["node"] as Node3D).get_children():
		if n is MeshInstance3D:
			for si in (n as MeshInstance3D).mesh.get_surface_count():
				verts += ((n as MeshInstance3D).mesh as ArrayMesh).surface_get_array_len(si)
	return [verts, (sk.chunks[k]["cols"] as Array).size()]


func _ufo_destroy_test() -> void:
	ud_f += 1
	if ud_f == 5:
		persist["bosses"]["boss_jailer"] = true
		if area != "world":
			_do_change("world")
		state = "play"
		player.position = cell_pos(free_near(SEEDS[0] + Vector2i(0, 5)))
		ensure_area(player.position, 2)
		player.cam.reset_smoothing()
	if ud_f < 150 or ud_f < ud_wait or player == null:
		return
	state = "play"
	use_pad = true
	var sk := skin as W3DSkin
	match ud_step:
		0:
			_debug_build_list()
			_debug_activate_mode("ufo_flight")
			ud_wait = ud_f + 120
			ud_step = 1
		1:
			for k in sk.chunks:
				if (Vector2(k) + Vector2(0.5, 0.5)).distance_to((ufo.at - sk.world_off) / sk.CHS) < 1.2 and not sk.job_keys.has(k):
					ud_orig[k] = _ud_size(sk, k)
			for kind in ["goblin", "skeleton", "wolf", "orc", "troll", "ogre"]:
				var e := spawn_enemy(kind, cell_pos(free_near(Vector2i((ufo.at + Vector2(ud_foes.size() * 1.5 - 4.0, 7.0)).floor()))), 1.6)
				ud_foes.append(e)
			ud_wait = ud_f + 10
			ud_step = 2
		2:      # il mirino insegue il mostro e si preme solo il tasto del laser
			if ud_foe >= ud_foes.size():
				Input.action_release("heavy")
				ud_step = 3
				return
			var foe = ud_foes[ud_foe]
			var key := "%d_%s" % [ud_foe, str(foe.kind)]
			if not ud_log.has(key):
				ud_log[key] = ud_f
				ufo.heat = 0.0
				ufo.overheated = false
			if enemies.has(foe):
				ufo.aim = foe.position / 16.0 - ufo.at
				if ufo.aim.length() > ufo.aim_max:
					ufo.at = foe.position / 16.0 - Vector2(0, 6)
				Input.action_press("heavy")
				if ud_f - int(ud_log[key]) > 600:
					ud_log[key] = "NON MUORE hp=%s" % str(ufo._mood(foe).get("hp", foe.hp))
					ud_foe += 1
			else:
				ud_log[key] = "morto in %d fotogrammi" % (ud_f - int(ud_log[key]))
				ud_foe += 1
		3:      # zone da visitare: villaggio, i luoghi principali della mappa e le grandi strutture
			ud_spots = [Vector2(SEEDS[0])]
			for i in range(1, mini(SEEDS.size(), 7)):
				ud_spots.append(Vector2(SEEDS[i]))
			var megas_seen := 0
			for mg in sk.megas:
				if W3DStructs.radius(str(mg[0])) > ufo.HUGE and megas_seen < 2:
					ud_spots.append((mg[1] as Vector2) + sk.world_off)
					megas_seen += 1
			ud_step = 4
		4:
			if ud_spot >= ud_spots.size():
				ud_step = 7
				return
			ufo.at = ud_spots[ud_spot]
			ufo.vel = Vector2.ZERO
			ud_wait = ud_f + 240
			ud_step = 5
		5:      # un bersaglio per ogni genere non ancora provato, ciascuno in un blocco diverso quando si puo'
			var chosen: Array = []
			ud_before = {}
			for t in ufo.targets_near(ufo.at, 30.0):
				if ud_kinds.has(t["kind"]) or ufo.BUILDINGS.has(t["kind"]) or not sk.chunks.has(t["chunk"]) or sk.job_keys.has(t["chunk"]) or ud_before.has(t["chunk"]):
					continue
				ud_kinds[t["kind"]] = true
				ud_before[t["chunk"]] = _ud_size(sk, t["chunk"])
				chosen.append(t)
			for t in chosen:
				ufo._damage(t, 99999.0)
				ud_broken.append([t, ud_before[t["chunk"]]])
			ud_wait = ud_f + 200
			ud_step = 6
		6:
			for row in ud_broken:
				var t: Dictionary = row[0]
				var before: Array = row[1]
				if row.size() > 2 or not sk.chunks.has(t["chunk"]):
					continue
				var after := _ud_size(sk, t["chunk"])
				ud_log["scenario_" + str(t["kind"])] = [after[0] - before[0], after[1] - before[1]]
				row.append(true)
				if int(after[0]) >= int(before[0]):
					ud_log["NON_SPARISCE_" + str(t["kind"])] = [before, after]
			get_viewport().get_texture().get_image().save_png("user://ufo_destroy_%d.png" % ud_spot)
			ud_spot += 1
			ud_step = 4
		7:      # raffica vera sul villaggio, poi uscita: tutto deve tornare com'era
			ufo.at = Vector2(SEEDS[0])
			ud_wait = ud_f + 240
			ud_step = 8
		8:
			var n := 0
			for t in ufo.targets_near(ufo.at, 12.0):
				ufo._damage(t, 99999.0)
				n += 1
			ud_log["raffica_oggetti"] = n
			ud_wait = ud_f + 300
			ud_step = 9
		9:
			get_viewport().get_texture().get_image().save_png("user://ufo_destroy_raffica.png")
			ud_log["restano_nel_raggio"] = ufo.targets_near(ufo.at, 12.0).map(func(t): return t["kind"])
			ufo_stop()
			ud_wait = ud_f + 400
			ud_step = 10
		10:
			var diff: Array = []
			var compared := 0
			for k in ud_orig:
				if sk.chunks.has(k):
					compared += 1
					if _ud_size(sk, k) != ud_orig[k]:
						diff.append([k, ud_orig[k], _ud_size(sk, k)])
			ud_log["blocchi_confrontati"] = compared
			ud_log["diversi_dopo_uscita"] = diff
			ud_log["tagli_rimasti"] = [sk.ufo_cut.size(), sk.ufo_holes.size()]
			for key_name in ud_log:
				print("DISTRUGGI ", key_name, " = ", ud_log[key_name])
			get_tree().quit()


var world_audit: WorldAudit = null      # prova --worldaudit (world_audit.gd)
var cd_f := 0
var cd_step := 0
var cd_wait := 0
var cd_log: Dictionary = {}


func _cd_shot(tag: String) -> void:
	get_viewport().get_texture().get_image().save_png("user://auto_%s.png" % tag)


func _cd_trigger(axis: int, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	Input.parse_input_event(e)


## bersaglio di un certo tipo con una rincorsa libera da ovest: [bersaglio, punto di partenza] oppure []
func _cd_runup(car, kinds: Array, length: float) -> Array:
	var found: Array = car.targets_near(cd_log["_home"], 45.0).filter(func(t): return kinds.has(t["kind"]))
	found.sort_custom(func(a, b): return (a["p"] as Vector2).distance_to(car.at) < (b["p"] as Vector2).distance_to(car.at))
	for t in found:
		var goal: Vector2 = t.get("p")
		var from := goal - Vector2(length + float(t["r"]) + 2.5, 0)
		var ok := true
		for i in int(length):
			ok = ok and car._free_car(from + Vector2(i, 0), 0.0)
		if ok:
			return [t, from]
	return []


## prova (--cardrive): guida, retromarcia, urto contro una casa, cose travolte, mostro investito, armi,
## riavvolgimento e uscita che rimette tutto com'era (user://auto_*.png)
func _car_drive_test() -> void:
	cd_f += 1
	if cd_f == 5:
		persist["bosses"]["boss_jailer"] = true
		if area != "world":
			_do_change("world")
		state = "play"
		player.position = cell_pos(free_near(SEEDS[0] + Vector2i(0, 5)))
		ensure_area(player.position, 2)
		player.cam.reset_smoothing()
	if cd_f < 150 or cd_f < cd_wait or player == null:
		return
	var sk := skin as W3DSkin
	var car = ufo
	match cd_step:
		0:
			state = "play"
			cd_log["_start"] = player.position
			cd_log["_home"] = player.position / 16.0
			cd_log["prima"] = [player.souls, player.kills]
			_debug_build_list()
			cd_log["voci_debug"] = debug_list.filter(func(x): return str(x[0]).begins_with("debug_mode:car_drive")).size()
			_debug_activate_mode("car_drive_time")
			cd_wait = cd_f + 150
			cd_step = 1
		1:
			cd_log["auto_avviata"] = car is CarDrive and not player.visible and car.has_device
			_cd_shot("1_partenza")
			cd_log["_a0"] = car.at
			Input.action_press("move_up")      # la levetta in avanti non deve fare niente
			cd_wait = cd_f + 30
			cd_step = 2
		2:
			cd_log["levetta_avanti_non_accelera"] = absf(car.speed) < 0.1 and car.at.distance_to(cd_log["_a0"]) < 0.1
			Input.action_release("move_up")
			cd_log["_a0"] = car.at
			cd_log["_dir"] = Vector2.from_angle(car.heading)
			_cd_trigger(JOY_AXIS_TRIGGER_RIGHT, 1.0)
			cd_wait = cd_f + 25
			cd_step = 3
		3:
			_cd_shot("2_in_corsa")
			cd_log["rt_accelera"] = (car.at - (cd_log["_a0"] as Vector2)).dot(cd_log["_dir"]) > 0.9
			cd_log["_h0"] = car.heading
			car.speed = maxf(car.speed, 6.0)
			Input.action_press("move_right")
			cd_wait = cd_f + 8
			cd_step = 31
		31:
			cd_log["levetta_sterza_a_destra"] = angle_difference(cd_log["_h0"], car.heading) > 0.05
			Input.action_release("move_right")
			_cd_trigger(JOY_AXIS_TRIGGER_RIGHT, 0.0)
			car.at = car._start_spot(cd_log["_home"])
			car.speed = 9.0
			cd_wait = cd_f + 1
			cd_step = 32
		32:
			_cd_trigger(JOY_AXIS_TRIGGER_LEFT, 1.0)
			cd_wait = cd_f + 14
			cd_step = 33
		33:
			cd_log["lt_frena"] = car.speed < 4.5      # solo rilasciando il gas, in 14 fotogrammi, si resta sopra 6
			_cd_trigger(JOY_AXIS_TRIGGER_LEFT, 0.0)
			cd_wait = cd_f + 90
			cd_step = 4
		4:      # retromarcia: da fermi si tiene il freno; il rettilineo libero resta dietro
			car.at = car._start_spot(cd_log["_home"])
			car.heading = wrapf(car.heading + PI, -PI, PI)
			car.speed = 0.0
			cd_log["_a0"] = car.at
			cd_log["_dir"] = -Vector2.from_angle(car.heading)
			_cd_trigger(JOY_AXIS_TRIGGER_LEFT, 1.0)
			cd_wait = cd_f + 30
			cd_step = 5
		5:
			cd_log["retromarcia"] = (car.at - (cd_log["_a0"] as Vector2)).dot(cd_log["_dir"]) > 0.4
			_cd_trigger(JOY_AXIS_TRIGGER_LEFT, 0.0)
			var run := _cd_runup(car, ["house", "chapel", "mausoleum"], 7.0)
			cd_log["casa_con_rincorsa"] = not run.is_empty()
			if run.is_empty():
				cd_step = 8
				return
			cd_log["_house"] = run[0]
			car.at = run[1]
			car.heading = 0.0
			car.speed = 0.0
			cd_wait = cd_f + 90
			cd_step = 6
		6:
			Input.action_press("car_gas")
			cd_wait = cd_f + 75
			cd_step = 7
		7:
			Input.action_release("car_gas")
			var house: Dictionary = cd_log["_house"]
			print("CASA bersaglio=", house, " auto=", car.at, " ostacoli_vicini=", sk.chunks[house["chunk"]]["cols"].filter(func(c): return (c[1] as Vector2).distance_to((house["p"] as Vector2) - sk.world_off) < 3.5) if sk.chunks.has(house["chunk"]) else [])
			cd_log["non_attraversa_la_casa"] = car.at.x < (house["p"] as Vector2).x - 1.0 or car.gone.has(house["id"])
			cd_log["urto_danneggia"] = car.damage.has(house["id"]) or car.gone.has(house["id"])
			_cd_shot("3_urto")
			cd_step = 8
		8:
			var run2 := _cd_runup(car, CarDrive.CRUSH, 6.0)
			cd_log["cosa_leggera"] = "" if run2.is_empty() else str(run2[0]["kind"])
			if run2.is_empty():
				cd_step = 11
				return
			cd_log["_thing"] = run2[0]
			car.at = run2[1]
			car.heading = 0.0
			car.speed = 0.0
			cd_wait = cd_f + 90
			cd_step = 9
		9:
			Input.action_press("car_gas")
			cd_wait = cd_f + 70
			cd_step = 10
		10:
			Input.action_release("car_gas")
			cd_log["travolta"] = car.gone.has(cd_log["_thing"]["id"])
			_cd_shot("4_travolta")
			cd_step = 11
		11:      # un mostro in mezzo alla strada
			car.at = car._start_spot(cd_log["_home"])
			car.heading = 0.0
			car.speed = 14.0
			var foe := spawn_enemy("goblin", (car.at + Vector2(2.4, 0)) * 16.0, 1.0)
			cd_log["_foe"] = foe
			car._ram(Vector2.RIGHT)
			cd_log["investe_il_mostro"] = not enemies.has(foe) or car._mood(foe).get("hp", foe.hp) < foe.hp
			car.speed = 0.0
			use_pad = true
			car.aim = Vector2(9, 1)
			cd_wait = cd_f + 90
			cd_step = 12
		12:
			use_pad = true
			var lb := InputEventJoypadButton.new()
			lb.button_index = JOY_BUTTON_LEFT_SHOULDER
			lb.pressed = true
			Input.parse_input_event(lb)
			cd_wait = cd_f + 20
			cd_step = 13
		13:
			cd_log["laser"] = car.laser_on and car.beam.visible
			_cd_shot("5_laser")
			var lb_up := InputEventJoypadButton.new()
			lb_up.button_index = JOY_BUTTON_LEFT_SHOULDER
			Input.parse_input_event(lb_up)
			Input.action_press("attack")
			cd_wait = cd_f + 22
			cd_step = 14
		14:
			_cd_shot("6_bomba")
			cd_log["bomba_lanciata"] = not car.bombs.is_empty()
			Input.action_release("attack")
			cd_wait = cd_f + 130
			cd_step = 15
		15:
			for t in car.targets_near(car.at, 16.0):
				car._damage(t, 9999.0)
			cd_log["_before"] = car.gone.size()
			cd_wait = cd_f + 200
			cd_step = 16
		16:
			_cd_shot("7_distruzione")
			Input.action_press("flask")
			cd_wait = cd_f + 200
			cd_step = 17
		17:
			Input.action_release("flask")
			cd_log["riavvolge"] = car.gone.size() < int(cd_log["_before"])
			# pendenza
			var best := -1.0
			var spot: Vector2 = car.at
			for dy in range(-120, 121, 4):
				for dx in range(-120, 121, 4):
					var q: Vector2 = (cd_log["_home"] as Vector2) + Vector2(dx, dy)
					var slope := absf(sk.elev_at(q.x + 1.3, q.y) - sk.elev_at(q.x - 1.3, q.y))
					if inb(Vector2i(q)) and slope > best:
						best = slope
						spot = q
			ensure_area(spot * 16.0, 2)
			car.at = spot
			car.heading = 0.0
			car.aim = Vector2(7, 4)
			cd_wait = cd_f + 300
			cd_step = 18
		18:
			_cd_shot("8_pendio")
			cd_log["fps"] = Engine.get_frames_per_second()
			var esc := InputEventJoypadButton.new()
			esc.button_index = JOY_BUTTON_START
			esc.pressed = true
			Input.parse_input_event(esc)
			cd_wait = cd_f + 5
			cd_step = 19
		19:
			cd_log["uscito"] = ufo == null and player.visible and player.is_processing() and player.position.distance_to(cd_log["_start"]) < 20.0
			cd_log["niente_macerie"] = sk.ufo_rubble.is_empty() and sk.ufo_gone_cells.is_empty()
			cd_log["dopo"] = [player.souls, player.kills]
			for k in cd_log.keys():
				if str(k).begins_with("_"):
					cd_log.erase(k)
			print("AUTO ", cd_log)
			get_tree().quit()


func _ufo_fps_test() -> void:
	ufo_movie_f += 1
	var sk := skin as W3DSkin
	if ufo_movie_f == 5:
		persist["bosses"]["boss_jailer"] = true
		for fl in [W3DCine.FLAG, Story.ESCAPE_INTRO, Story.INV]:      # senza, partono le cutscene dell inizio e coprono la prova
			Story.flags(self)[fl] = true
		if area != "world":
			_do_change("world")
		state = "play"
		var spot := Missions.radura_cell(self)
		ensure_area(cell_pos(spot), 2)
		player.position = cell_pos(spot)
		player.cam.reset_smoothing()
		return
	if ufo_movie_f < 200 or player == null:
		return
	player.hp = player.max_hp
	player.inv = 1.0
	if fps_step < 20:
		side_scroll_spawn_t = 100.0
		side_scroll_laser_cd = 100.0
	match fps_step:
		0:
			state = "play"
			fps_curve0 = sk.curve
			_side_scroll_start("temporal_clearing")
			fps_step = 1
			fps_wait = ufo_movie_f + 60
		1:
			if sk.ufo_show_active():
				fps_wait = ufo_movie_f + 30
			elif ufo_movie_f >= fps_wait:
				_side_scroll_take_weapon("rocket")
				fps_step = 2
				fps_wait = ufo_movie_f + 70
		2:      # la scritta dall'alto, in due momenti diversi
			if ufo_movie_f == fps_wait - 28:
				_fps_shot_png("alto_1")
			if ufo_movie_f == fps_wait:
				_fps_shot_png("alto_2")
				_side_scroll_fire_temporal_weapon()      # dall'alto non si spara
				fps_log["dall_alto_non_spara"] = side_scroll_temporal_shots.is_empty() and side_scroll_shots_left == TEMPORAL_FPS_SHOTS
				var ke := InputEventJoypadButton.new()
				ke.button_index = JOY_BUTTON_LEFT_STICK
				ke.pressed = true
				Input.parse_input_event(ke)
				fps_step = 3
				fps_wait = ufo_movie_f + 45
		3:
			if ufo_movie_f >= fps_wait:
				fps_log["l3_attiva"] = sk.fpv
				_fps_aim(sk, Vector3.ZERO)
				fps_step = 4
				fps_wait = ufo_movie_f + 3
		4:
			if ufo_movie_f >= fps_wait:
				_fps_shot_png("fps_mira")
				sk.fpv_pitch = 0.0                      # colpo volutamente sbagliato: dritto davanti, l'ufo e' in alto
				sk.cam.rotation.x = 0.0
				fps_step = 5
		5:      # lo sguardo si aggiorna al fotogramma dopo
			sk.side_scroll_temporal_update(side_scroll_ufo_t, false, 0.0, side_scroll_flight, side_scroll_flight_phase)
			var on_screen := sk.cam.unproject_position(sk.fp_muzzle()) / Vector2(sk.vp.size)
			print("UFOFPS punta dell'arma temporale sullo schermo: ", on_screen.snappedf(0.01))
			fps_log["parte_dall_arma"] = on_screen.x > 0.55 and on_screen.y > 0.55 and sk.fp_gun != null and sk.fp_gun.visible
			_side_scroll_fire_temporal_weapon()
			fps_log["sparo_parte"] = side_scroll_temporal_shots.size() == 1
			fps_step = 6
		6:
			if side_scroll_temporal_shots.is_empty():
				fps_log["colpo_mancato_ne_restano_2"] = side_scroll_ufo_hits == 0 and side_scroll_shots_left == 2 and side_scroll_weapon_t > 0.0
				fps_step = 7
				fps_wait = ufo_movie_f + 20
		7:      # un colpo mirato in anticipo: deve andare a segno
			if ufo_movie_f >= fps_wait:
				_fps_aim(sk, Vector3.ZERO)
				fps_step = 8
				fps_wait = ufo_movie_f + 2
		8:
			if ufo_movie_f >= fps_wait:
				_fps_aim(sk, Vector3.ZERO)
				fps_step = 9
		9:
			_side_scroll_fire_temporal_weapon()
			fps_step = 10
			fps_wait = ufo_movie_f + 6
		10:
			if ufo_movie_f == fps_wait:
				_fps_shot_png("fps_colpo")
			if side_scroll_temporal_shots.is_empty() and ufo_movie_f > fps_wait:
				fps_log["colpo_a_segno_ne_resta_1"] = side_scroll_ufo_hits == 1 and side_scroll_shots_left == 1 and side_scroll_weapon_t > 0.0
				_fps_shot_png("fps_segno")
				fps_step = 11
				fps_wait = ufo_movie_f + 60
		11:      # il terzo colpo finisce a terra: l'arma e' scarica
			if ufo_movie_f >= fps_wait and side_scroll_weapon_t > 0.0 and side_scroll_temporal_shots.is_empty():
				sk.fpv_pitch = -0.6
				sk.cam.rotation.x = -0.6
				_side_scroll_fire_temporal_weapon()
				fps_wait = ufo_movie_f + 40
			elif ufo_movie_f >= fps_wait:
				fps_log["tre_colpi_poi_scarica"] = side_scroll_weapon_t <= 0.0 and side_scroll_ufo_hits == 1
				# finiti i colpi la visuale resta quella: si esce solo con F7
				fps_log["non_torna_da_solo"] = sk.fpv
				_fps_shot_png("fps_dopo")
				var back := InputEventKey.new()
				back.physical_keycode = KEY_V
				back.pressed = true
				Input.parse_input_event(back)
				fps_step = 111
				fps_wait = ufo_movie_f + 20
		111:
			if ufo_movie_f >= fps_wait:
				fps_log["v_torna_in_terza"] = not sk.fpv
				fps_log["a_mani_vuote_niente_arma"] = side_scroll_weapon_t <= 0.0
				_fps_shot_png("alto_dopo")
				fps_step = 13
				fps_wait = ufo_movie_f + 20
		13:      # pericolo mentre si mira
			if ufo_movie_f >= fps_wait:
				_side_scroll_take_weapon("plasma")
				sk.fpv_set(true)
				_side_scroll_spawn_drop("tostapane")
				side_scroll_drops.back()["target"] = player.position / Game.TS
				fps_step = 14
				fps_wait = ufo_movie_f + 24
		14:
			if ufo_movie_f >= fps_wait:
				fps_log["avviso_pericolo"] = side_scroll_danger()
				_fps_aim(sk, Vector3.ZERO)
				_fps_shot_png("fps_pericolo")
				for i in range(side_scroll_drops.size() - 1, -1, -1):
					_side_scroll_remove_drop(i)
				fps_step = 15
		15:      # si arriva all'ottavo colpo mirando
			if not is_instance_valid(side_scroll_ufo):      # lo scontro e' finito fuori dal previsto: si dice perche' e si chiude
				print("UFOFPS ufo sparito: attivo ", side_scroll_active, " colpi ", side_scroll_ufo_hits, " danni ", side_scroll_ufo_damage, " stato ", state, " cutscene ", sk.ufo_show_active(), " ", fps_log)
				get_tree().quit(1)
				return
			if side_scroll_ufo_hits < TEMPORAL_UFO_HITS_TO_ESCAPE:
				if side_scroll_weapon_t <= 0.0 and side_scroll_temporal_shots.is_empty():
					_side_scroll_take_weapon(["rocket", "shotgun", "plasma"][side_scroll_ufo_hits % 3])
					sk.fpv_set(true)
					fps_wait = ufo_movie_f + 12
				elif side_scroll_temporal_shots.is_empty() and side_scroll_weapon_cd <= 0.0 and ufo_movie_f >= fps_wait:
					_fps_aim(sk, Vector3.ZERO)
					sk.cam.rotation = Vector3(sk.fpv_pitch, sk.fpv_yaw, 0.0)
					_side_scroll_fire_temporal_weapon()
					fps_log["tiri_finali"] = int(fps_log.get("tiri_finali", 0)) + 1
			if sk.ufo_show_active():
				fps_log["vittoria_avvia_uscita"] = side_scroll_ufo_hits == TEMPORAL_UFO_HITS_TO_ESCAPE and not sk.fpv and side_scroll_aim_fx == null
				fps_step = 20
		20:
			if not fps_log.has("danni_per_arma"):
				var ok := true
				var seen := {}
				var keep := [side_scroll_ufo_damage, side_scroll_ufo_hits, side_scroll_ufo_escape_t, side_scroll_defeat_pending]
				for fam in TEMPORAL_WEAPONS:
					side_scroll_ufo_damage = 0
					side_scroll_ufo_hits = 0
					side_scroll_ufo_escape_t = 0.0
					_side_scroll_register_ufo_hit(fam)
					seen[fam] = side_scroll_ufo_damage
					ok = ok and Rpg.FAM.has(fam) and W3DChrono.has(str(TEMPORAL_WEAPONS[fam])) and W3DSkin.FP_GUNS.has(fam)
				side_scroll_ufo_damage = keep[0]
				side_scroll_ufo_hits = keep[1]
				side_scroll_ufo_escape_t = keep[2]
				side_scroll_defeat_pending = keep[3]
				fps_log["danni_per_arma"] = ok and seen == {"rocket": 6, "shotgun": 3, "plasma": 3, "pistol": 2, "laserpistol": 2}
			if not sk.ufo_show_active() and not side_scroll_active:
				fps_step = 21
				fps_wait = ufo_movie_f + 30
		21:
			if ufo_movie_f >= fps_wait:
				fps_log["curvatura_ripristinata"] = is_equal_approx(sk.curve, fps_curve0) and not sk.fpv
				for e in enemies.duplicate():
					enemies.erase(e)
					e.queue_free()
				sk.fpv_set(true)
				fps_step = 22
				fps_wait = ufo_movie_f + 10
		22:      # colpi dell'eroe in 3D: un bersaglio fermo 5 unita' davanti
			if ufo_movie_f >= fps_wait:
				var lane := Vector2(0, -1)
				for a in 24:
					var cand := Vector2.from_angle(TAU * a / 24.0)
					var clear := true
					for step_n_ in range(1, 22):
						var q: Vector2 = player.position + cand * 8.0 * step_n_
						if solid_at(q) or not free_at(q, 6.0):
							clear = false
							break
					if clear:
						lane = cand
						break
				sk.fpv_yaw = atan2(-lane.x, -lane.y)
				var foe := spawn_enemy("goblin", player.position + lane * 80.0, 1.0)
				foe.set_process(false)
				fps_log["foe"] = foe
				_fps_parrow(sk, 0.75)          # alto: deve passare sopra
				fps_log["hp0"] = foe.hp
				var born: PArrow = _fps_parrows().back()
				var m2 := sk.cam.unproject_position(Vector3(born.position.x / 16.0, born.alt, born.position.y / 16.0)) / Vector2(sk.vp.size)
				print("UFOFPS punta dell'arma normale sullo schermo: ", m2.snappedf(0.01))
				fps_log["bastone_parte_dall_arma"] = m2.x > 0.55 and m2.y > 0.55
				fps_step = 23
				fps_wait = ufo_movie_f + 12
		23:
			if ufo_movie_f == fps_wait - 8:
				var up := _fps_parrows()
				fps_log["in_alto_sale"] = not up.is_empty() and (up[0] as PArrow).height > 2.5
			if ufo_movie_f >= fps_wait:
				fps_log["in_alto_manca"] = (fps_log["foe"] as Enemy).hp == float(fps_log["hp0"])
				for a in _fps_parrows():
					a.queue_free()
				_fps_parrow(sk, -0.7)          # in basso: finisce a terra prima del bersaglio
				fps_step = 24
				fps_wait = ufo_movie_f + 14
		24:
			if ufo_movie_f >= fps_wait:
				fps_log["in_basso_a_terra"] = _fps_parrows().is_empty() and (fps_log["foe"] as Enemy).hp == float(fps_log["hp0"])
				var tp3: Vector2 = (fps_log["foe"] as Enemy).position / 16.0
				var flat: float = (player.position / 16.0).distance_to(tp3)
				var to3: Vector2 = tp3 - player.position / 16.0
				sk.fpv_yaw = atan2(-to3.x, -to3.y)
				_fps_parrow(sk, atan2(sk.elev_at(tp3.x, tp3.y) + 0.9 - sk.cam.position.y, flat))      # mirino sul bersaglio
				fps_log["_arrow"] = _fps_parrows().back()
				fps_step = 25
				fps_wait = ufo_movie_f + 20
		25:
			if is_instance_valid(fps_log.get("_arrow")) and is_instance_valid(fps_log.get("foe")) and not (fps_log["_arrow"] as PArrow).is_queued_for_deletion():
				var ar := fps_log["_arrow"] as PArrow
				var fe := fps_log["foe"] as Enemy
				print("UFOFPS volo d=", snappedf(fe.position.distance_to(ar.position), 0.1), " h=", snappedf(ar.height, 0.01), " muro=", solid_at(ar.position), " hp=", snappedf(fe.hp, 0.1), " pos=", ar.position.snapped(Vector2.ONE), " nemico=", fe.position.snapped(Vector2.ONE))
			if ufo_movie_f >= fps_wait:
				fps_log.erase("_arrow")
				var f2: Variant = fps_log["foe"]
				fps_log["dritto_colpisce"] = not is_instance_valid(f2) or (f2 as Enemy).hp < float(fps_log["hp0"])
				fps_log.erase("foe")
				print("UFOFPS ", fps_log, " curva=", sk.curve, " attesa=", fps_curve0)
				get_tree().quit()
	if ufo_movie_f > 6000:
		print("UFOFPS FERMO al passo ", fps_step, " ", fps_log, " colpi=", side_scroll_ufo_hits)
		get_tree().quit()


## prova: con un solo invasore rimasto (quello nato in un ostacolo) la liberazione del villaggio si deve poter chiudere
var inv_f := 0
var inv_log: Dictionary = {}


func _invasion_test() -> void:
	inv_f += 1
	var sk := skin as W3DSkin
	if inv_f == 5:
		persist["bosses"]["boss_jailer"] = true
		if area != "world":
			_do_change("world")
		var fl := Story.flags(self)
		fl.erase(Story.INV)
		fl[Story.ESCAPE_INTRO] = true
		fl["inv_shown"] = true
		fl[W3DCine.FLAG] = true
		fl[Story.CHRONO] = true
		fl["inv_dead"] = [4, 9, 8, 10, 3, 7, 2, 5, 0, 1]      # come nella partita rimasta bloccata: manca il 6
		# stesse posizioni di una partita vera: si tolgono soltanto i mostri gia' uccisi
		for sp in spawns:
			if sp.get("story", "") == "invasione" and Story.is_dead(self, sp) and sp.get("node") != null and is_instance_valid(sp["node"]):
				enemies.erase(sp["node"])
				(sp["node"] as Node).queue_free()
				sp["node"] = null
		Story.left_n = 1
		player.position = cell_pos(free_near(SEEDS[0] + Vector2i(0, 4)))
		ensure_area(player.position, 2)
		player.cam.reset_smoothing()
		return
	if inv_f < 6 or player == null:
		return
	state = "play" if inv_f < 700 else state
	player.hp = player.max_hp
	player.inv = 1.0
	if inv_f == 90:
		var foes := Story.invaders(self)
		inv_log["uno_rimasto"] = foes.size() == 1 and int(foes[0]["e"]["sid"]) == 6
		inv_log["nato_in_un_ostacolo"] = not sk.world_free(foes[0]["e"]["pos"], 5.0)
		inv_log["contatore"] = Story.invaders_counter(self) == 1
	if inv_f == 420:
		var foes2 := Story.invaders(self)
		var open := Story._reachable(self)
		var cell := Vector2i((foes2[0]["p"] as Vector2) / 16.0)
		var near_ok := false
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				near_ok = near_ok or open.has(cell + Vector2i(dx, dy))
		inv_log["ora_raggiungibile"] = near_ok
		var arrows := obj_targets().filter(func(t): return t["n"] == "MOSTRO")
		inv_log["freccia_sul_mostro"] = arrows.size() == 1 and (arrows[0]["p"] as Vector2).distance_to(foes2[0]["p"]) < 2.0
		print("INVTEST celle raggiungibili=", open.size(), " mostro a ", cell, " distanza eroe=", int(player.position.distance_to(foes2[0]["p"]) / 16.0))
		# rete di sicurezza: lo si lascia lontano e si aspetta
		var far := cell
		var best := 0.0
		for c in open:
			var d := player.position.distance_to(cell_pos(c))
			if d > best:
				best = d
				far = c
		Story._move_invader(self, foes2[0], cell_pos(far))
		Story.inv_idle = Story.INV_PATIENCE + 0.1      # l'attesa e' gia' scaduta
		Story.inv_check_t = 3.9      # il controllo del gioco passa ogni 3 secondi: non si aspetta il giro successivo
		inv_log["_far"] = best / 16.0
		get_viewport().get_texture().get_image().save_png("user://invasione_contatore.png")
	if inv_f == 520:
		var foes3 := Story.invaders(self)
		var now := player.position.distance_to(foes3[0]["p"]) / 16.0
		print("INVTEST rete di sicurezza: da ", int(inv_log["_far"]), " celle a ", int(now))
		inv_log.erase("_far")
		inv_log["viene_allo_scoperto"] = now < 16.0
		get_viewport().get_texture().get_image().save_png("user://invasione_freccia.png")
		var node: Variant = foes3[0]["e"].get("node")
		if node != null and is_instance_valid(node):
			(node as Enemy).hurt(999999.0, Vector2.RIGHT, 0.0, false)
	if inv_f == 640:
		inv_log["villaggio_libero"] = Story.village_free(self)
		inv_log["contatore_sparito"] = Story.invaders_counter(self) == 0
	if inv_f == 660:
		state = "loading"
		loading_title = false
	if inv_f == 664:
		get_viewport().get_texture().get_image().save_png("user://carico_semplice.png")
		loading_title = true
	if inv_f == 668:
		get_viewport().get_texture().get_image().save_png("user://carico_titolo.png")
	if inv_f == 700:
		print("INVTEST ", inv_log)
		get_tree().quit()


## prova a schermate del villaggio anni '80 (user://anni80_*.png): prima, dopo, e i goblin armati che sparano
var a80_shots := 0
var a80_hp := 0.0


func _anni80_test() -> void:
	ufo_movie_f += 1
	var sk := skin as W3DSkin
	var village: Vector2i = SEEDS[0]
	if ufo_movie_f == 5:
		for a: String in OS.get_cmdline_user_args():
			if a.begins_with("--tilt="):      # la camera inclinata (2 = 60 gradi, 3 = 48)
				settings["tilt"] = int(a.substr(7))
		persist["bosses"]["boss_jailer"] = true
		if area != "world":
			_do_change("world")
		state = "play"
		Story.flags(self)[Story.INV] = true
		Story.flags(self)[W3DCine.FLAG] = true
		Story.flags(self)[Story.CHRONO] = true
		for e in enemies.duplicate():
			enemies.erase(e)
			e.queue_free()
		player.position = cell_pos(free_near(village + Vector2i(0, 4)))
		ensure_area(player.position, 2)
		player.cam.reset_smoothing()
		return
	if player != null and ufo_movie_f > 5:
		player.hp = player.max_hp
		if ufo_movie_f < 625 or ufo_movie_f >= 765:
			player.inv = 1.0
		state = "play"
		spawn_t = 100.0
	var spots := {"a": Vector2i(0, 4), "b": Vector2i(-12, -4), "c": Vector2i(11, 8)}
	var plan := [[300, "a", "prima"], [330, "b", "prima"], [360, "c", "prima"], [560, "a", "dopo"], [590, "b", "dopo"], [620, "c", "dopo"]]
	for step in plan:
		if ufo_movie_f == int(step[0]) - 25:
			player.position = cell_pos(free_near(village + (spots[step[1]] as Vector2i)))
			player.cam.reset_smoothing()
		if ufo_movie_f == int(step[0]):
			get_viewport().get_texture().get_image().save_png("user://anni80_%s_%s.png" % [step[2], step[1]])
	if ufo_movie_f == 390:
		player.position = cell_pos(free_near(village + Vector2i(0, 4)))
		print("ANNI80 nascosti prima della prova=", sk.ed_hide_keys.size())
		anni80_set(true)
	if ufo_movie_f == 625:
		var rep := {}
		for sl in sk.era80.slots.values():
			rep[sl["kind"]] = int(rep.get(sl["kind"], 0)) + 1
		print("ANNI80 posti: ", rep, " presenti=", sk.era80.live.size())
		for k in sk.era80.live:
			if str(k).begins_with("neon:"):
				var rc: Dictionary = sk.era80.live[k]
				var tp: Vector3 = rc["top"]
				var od: Vector2 = rc["out"]
				# verticale come un muro, rivolta come la facciata, porta verso il basso dello schermo
				var nm: Vector3 = rc["normal"]
				print("ANNI80 INSEGNA ", _anni80_sign_name(sk, k), ": verticale=", tp == Vector3.UP and absf(nm.y) < 0.001, " rivolta_come_la_porta=", Vector2(nm.x, nm.z).dot(od) > 0.99, " porta_in_basso=", od.y > 0.75)
	if ufo_movie_f > 625 and ufo_movie_f < 760 and a80_shots < 2:
		var g2: Variant = anni80_foes[0] if not anni80_foes.is_empty() else null
		if g2 != null and is_instance_valid(g2):
			if a80_shots == 0 and g2.gun_aim > 0.0 and g2.gun_aim < 0.4:
				get_viewport().get_texture().get_image().save_png("user://anni80_mira.png")
				a80_shots = 1
			elif a80_shots == 1 and g2.gun_burst == 0 and g2.gun_aim <= 0.0:
				var bullets := 0
				for n in fx.get_children():
					if n is Projectile and (n as Projectile).style == "bullet":
						bullets += 1
				print("ANNI80 raffica partita, proiettili in volo=", bullets)
				get_viewport().get_texture().get_image().save_png("user://anni80_sparo.png")
				a80_shots = 2
	# davanti a ogni insegna, per guardarla
	var signs: Array = []
	if ufo_movie_f >= 765 and sk != null:
		for k in sk.era80.slots:
			if str(k).begins_with("neon:"):
				signs.append(sk.era80.slots[k])
		signs.sort_custom(func(a, b): return int(a["n"]) < int(b["n"]))
	if ufo_movie_f == 762:      # via i banditi prima del giro delle insegne
		for e in anni80_foes:
			if is_instance_valid(e):
				enemies.erase(e)
				e.queue_free()
		anni80_foes.clear()
	for i in 6:      # ogni insegna dall'alto e in prima persona
		if i / 2 < signs.size() and ufo_movie_f == 765 + i * 45:
			var door: Vector2 = (signs[i / 2]["p"] as Vector2) + sk.world_off
			sk.fpv_set(false)
			player.position = cell_pos(free_near(Vector2i(door + Vector2(0.0, 3.0 if i % 2 == 0 else 7.0))))
			player.cam.reset_smoothing()
			if i % 2 == 1:
				player.face = Vector2(0, -1)
				sk.fpv_set(true)
				sk.fpv_pitch = 0.12
		if i / 2 < signs.size() and ufo_movie_f == 765 + i * 45 + 38:
			get_viewport().get_texture().get_image().save_png("user://anni80_insegna_%d.png" % i)
	if ufo_movie_f == 1040:
		sk.fpv_set(false)
		anni80_set(false)
	if ufo_movie_f == 1075:
		print("ANNI80 dopo la disattivazione: oggetti=", sk.era80.live.size(), " nascosti=", sk.ed_hide_keys.size(), " scatti=", a80_shots)
		get_tree().quit()


## prova dell'editor sulle cutscene della Radura (ATTENZIONE: l'editor salva da solo, ripristinare scenes/ufo_show/entrata.tscn e uscita.tscn)
func _ufo_edit_test() -> void:
	ufo_movie_f += 1
	var sk := skin as W3DSkin
	if ufo_movie_f == 5:
		persist["bosses"]["boss_jailer"] = true
		if area != "world":
			_do_change("world")
		state = "play"
		var spot := Missions.radura_cell(self)
		ensure_area(cell_pos(spot), 2)
		player.position = cell_pos(spot)
		player.cam.reset_smoothing()
		return
	var plan := {420: "ufo_entrata", 560: "ufo_uscita", 700: "ufo"}
	for at in plan:
		var cid: String = plan[at]
		if ufo_movie_f == at:
			state = "play"
			print("EDITTEST apro ", cid, " = ", sk.open_cine_editor(false, cid))
		elif ufo_movie_f == at + 20:
			sk.cine.seek(5.6 if cid == "ufo_entrata" else 6.4)
		elif ufo_movie_f == at + 60:
			var img := get_viewport().get_texture().get_image()
			img.save_png("user://edit_%s.png" % cid)
		elif ufo_movie_f == at + 70:
			var ed: W3DCineEdit = sk.cine.ed
			var names: Array = ed.names()
			var report := []
			for i in names.size():
				ed.tr = i
				ed.ki = 0
				if ed.keys().is_empty():
					continue
				sk.cine.seek(5.13)
				var before: int = ed.keys().size()
				ed._add_key()
				report.append("%s %d->%d campi=%d" % [names[i], before, ed.keys().size(), ed.fields().size()])
			print("EDITTEST keyframe: ", report)
			# modifica di un valore: il raggio della bolla deve cambiare quello che si vede
			ed.tr = names.find("bolla")
			sk.cine.seek(5.13)
			for j in ed.keys().size():
				if absf(float(ed.keys()[j]["t"]) - 5.13) < 0.001:
					ed.ki = j
			var f0: Array = ed.fields()
			for j in f0.size():
				if str(f0[j][0]) == "s":
					ed.fi = j
			sk.cine.update(0.0)
			var lib: W3DUfoShow = sk.cine.stage if sk.cine.stage != null else sk.cine.fxs
			if sk.cine.id == "ufo":
				sk.cine.seek(1.5)
				for j in ed.keys().size():
					if absf(float(ed.keys()[j]["t"]) - 1.5) < 0.001:
						ed.ki = j
				sk.cine.update(0.0)
			var f1: Array = ed.fields()
			for j in f1.size():
				if str(f1[j][0]) == "s":
					ed.fi = j
			print("EDITTEST campo scelto: ", ed.fields()[ed.fi][0], " keyframe a ", ed.cur()["t"])
			var r0: float = lib.bubble_r
			ed._adjust(1.0, 10.0)
			sk.cine.update(0.0)
			print("EDITTEST raggio bolla prima=", snappedf(r0, 0.1), " dopo=", snappedf(lib.bubble_r, 0.1))
			sk.cine.finish(false)
			print("EDITTEST chiuso: stato=", state, " radura rimossa=", not is_instance_valid(sk.side_scroll_temporal_ufo))
	if ufo_movie_f == 800:
		get_tree().quit()


## prova a video delle due cutscene dell'ufo: con --ufoshow --ufomovie salva i fotogrammi in user://ufoshow
func _ufo_movie_test() -> void:
	ufo_movie_f += 1
	var sk := skin as W3DSkin
	if ufo_movie_step == 0 and ufo_movie_f == 5:
		DirAccess.make_dir_recursive_absolute("user://ufoshow")
		persist["bosses"]["boss_jailer"] = true
		if area != "world":
			_do_change("world")
		state = "play"
		var spot := Missions.radura_cell(self)
		ensure_area(cell_pos(spot), 2)
		player.position = cell_pos(spot + Vector2i(-3, 9))
		player.cam.reset_smoothing()
		ufo_movie_step = 1
		ufo_movie_wait = ufo_movie_f + 420
		return
	if player != null:
		player.hp = player.max_hp
	if ufo_movie_step == 1 and ufo_movie_f >= ufo_movie_wait:
		state = "play"
		_side_scroll_start("temporal_clearing")
		print("UFOMOVIE entrata: fotogramma ", Engine.get_process_frames(), " quota=", sk.elev_at(side_scroll_temporal_center.x, side_scroll_temporal_center.y), " attiva=", sk.ufo_show_active())
		ufo_movie_step = 2
		ufo_movie_wait = 0
	elif ufo_movie_step == 2 and not sk.ufo_show_active():
		print("UFOMOVIE entrata finita: fotogramma ", Engine.get_process_frames(), " stato=", state)
		ufo_movie_step = 3
		ufo_movie_wait = ufo_movie_f + 75
		side_scroll_spawn_t = 100.0
		side_scroll_laser_cd = 100.0
	elif ufo_movie_step == 3 and ufo_movie_f >= ufo_movie_wait:
		for i in TEMPORAL_UFO_HITS_TO_ESCAPE:
			_side_scroll_register_ufo_hit()
		print("UFOMOVIE ultimo colpo: fotogramma ", Engine.get_process_frames())
		ufo_movie_step = 4
	elif ufo_movie_step == 4 and sk.ufo_show_active():
		ufo_movie_step = 5
	elif ufo_movie_step == 5 and not sk.ufo_show_active():
		print("UFOMOVIE uscita finita: fotogramma ", Engine.get_process_frames(), " stato=", state, " scontro_chiuso=", not side_scroll_active)
		ufo_movie_step = 6
		ufo_movie_wait = ufo_movie_f + 45
	elif ufo_movie_step == 6 and ufo_movie_f >= ufo_movie_wait:
		get_tree().quit()
	if ufo_movie_step >= 2 and ufo_movie_f % 6 == 0 and not OS.get_cmdline_user_args().has("--noframes"):
		var tag := "x"
		var at := 0.0
		if sk.ufo_show_active():
			tag = "in" if sk.cine.id == "ufo_entrata" else "out"
			at = sk.cine.t
		var img := get_viewport().get_texture().get_image()
		img.resize(640, 360)
		img.save_png("user://ufoshow/%s_%05d_%05.2f.png" % [tag, ufo_movie_f, at])


var hz_n := 0
var hz_t := 0.0
var st_n := 0
func _sotto_shot() -> void:
	# prova della trasparenza attorno all'eroe (--sottoshot): lo mette sotto un albero e dietro una casa, poi scatta
	st_n += 1
	if st_n == 5 and area != "world":
		_do_change("world")
	if OS.get_cmdline_user_args().has("--potere"):
		if st_n == 300:
			persist["bosses"]["boss_jailer"] = true
			player.max_hp = 99999.0
			player.hp = 99999.0
			player.position = (Vector2(SEEDS[0]) + Vector2(3.5, 6.5)) * 16.0
			Story.power_up(self)
		if st_n > 300 and state == "dialog":
			state = "play"
		if st_n in [650, 1050]:
			print("POTERE sing=", Story.sing(self), " sing80=", Chrono.sing80, " eighties=", Chrono.eighties(), " slots=", (skin as W3DSkin).era80.slots.size(), " live=", (skin as W3DSkin).era80.live.size(), " shown=", (skin as W3DSkin).era80.shown)
		if st_n in [700, 1100]:
			get_viewport().get_texture().get_image().save_png("user://potere_%d.png" % st_n)
		if st_n == 1101:
			Story.flags(self)[Story.SING] = 0
		if st_n == 1120:
			get_viewport().get_texture().get_image().save_png("user://potere_flash.png")
		if st_n == 1500:
			get_viewport().get_texture().get_image().save_png("user://potere_dopo.png")
			get_tree().quit()
		return
	if st_n == 400 or st_n == 900:
		var want := "c" if st_n == 400 else "b"
		var best := Vector2.ZERO
		var bd := 1e9
		var sk3 := skin as W3DSkin
		var base: Vector2 = Vector2(SEEDS[0]) + Vector2(3.5, 0.5)
		for ck in sk3.chunks:
			for cl in sk3.chunks[ck].get("cols", []):
				if str(cl[0]) != want:
					continue
				if want == "b" and (cl[2] as Vector2).length() < 2.0:
					continue
				if want == "c" and float(cl[2]) > 1.5:
					continue
				var wp: Vector2 = (cl[1] as Vector2) + sk3.world_off
				var d := wp.distance_to(base)
				if d < bd and d > 3.0:
					bd = d
					best = wp
		print("SOTTO ", want, " a ", best, " d=", bd, " chunks=", sk3.chunks.size())
		if bd < 1e8:
			player.position = best * 16.0
	if st_n == 600 or st_n == 1100:
		get_viewport().get_texture().get_image().save_png("user://sotto_%d.png" % st_n)
	if st_n > 1120:
		get_tree().quit()


var hz_marks: Array = []
var hb_groups: Dictionary = {}
var hb_names: Array = []
var hb_i := -1
var hb_win := 0.0
var hb_cnt := 0
func _hb_set(i: int, on: bool) -> void:
	if i < 0 or i >= hb_names.size():
		return
	for n in hb_groups[hb_names[i]]:
		if is_instance_valid(n):
			n.set_process(on)
func _hb_bisect(dt: float) -> void:
	if hz_t < 12.0:
		return
	if hb_names.is_empty():
		for n in get_tree().root.find_children("*", "", true, false):
			if n.has_method("_process") and n.is_processing() and n.get_script() != null and n != self:
				var key: String = n.get_script().resource_path.get_file()
				if not hb_groups.has(key):
					hb_groups[key] = []
				hb_groups[key].append(n)
		hb_names = hb_groups.keys()
		print("HB gruppi: ", hb_names)
	hb_win += dt
	if dt > 0.1:
		hb_cnt += 1
	if hb_win > 10.0:
		print("HB senza ", "base" if hb_i < 0 else hb_names[hb_i], " : scatti>100ms = ", hb_cnt)
		_hb_set(hb_i, true)
		hb_i += 1
		hb_win = 0.0
		hb_cnt = 0
		_hb_set(hb_i, false)
		if hb_i >= hb_names.size():
			get_tree().quit()
class HzMark extends Node:
	var first := true
	static var t0 := 0
	var last_proc := 0.0
	func _process(_d: float) -> void:
		if first:
			t0 = Time.get_ticks_usec()
		else:
			last_proc = float(Time.get_ticks_usec() - t0) / 1000.0
func _radura_hitch(dt: float) -> void:
	# prova dei micro-blocchi della Radura (--radurahitch): cammina in cerchio 60 s e segnala i fotogrammi lenti
	if hz_n == 0:
		var a := HzMark.new()
		a.process_priority = -10000
		add_child(a)
		var b := HzMark.new()
		b.first = false
		b.process_priority = 10000
		add_child(b)
		hz_marks = [a, b]
	hz_n += 1
	hz_t += dt
	if hz_n == 5:
		if area != "world":
			_do_change("world")
	if hz_n == 20 and OS.get_cmdline_user_args().has("--solo"):
		state = "play"
		persist["bosses"]["boss_jailer"] = true
		player.max_hp = 99999.0
		player.hp = 99999.0
		player.position = (Vector2(SEEDS[0]) + Vector2(3.5, 0.5)) * 16.0
	elif hz_n == 20:
		state = "play"
		player.max_hp = 99999.0
		player.hp = 99999.0
		if OS.get_cmdline_user_args().has("--piazza"):
			player.position = (Vector2(SEEDS[0]) + Vector2(3.5, 0.5)) * 16.0
		_side_scroll_start("temporal_clearing")
	if hz_n == 60 and OS.get_cmdline_user_args().has("--libero"):
		Story.flags(self)[Story.INV] = true
	if hz_n == 60 and OS.get_cmdline_user_args().has("--nokn"):
		for e in enemies:
			if is_instance_valid(e) and str(e.kind).contains("knight_fallen"):
				e.queue_free()
	if hz_n > 40 and side_scroll_active:
		var a := hz_t * 0.9
		player.position += Vector2(cos(a), sin(a)) * 60.0 * dt
	if hz_n > 40 and dt > 0.04:
		print("HZ ", snappedf(hz_t, 0.1), " ", snappedf(dt * 1000.0, 1.0), "ms procfase=", snappedf((hz_marks[1].last_proc if hz_marks.size() > 1 else 0.0), 1.0), " enemies=", enemies.size(), " drops=", side_scroll_drops.size(), " shots=", side_scroll_temporal_shots.size(), " nodes=", Performance.get_monitor(Performance.OBJECT_NODE_COUNT), " draws=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " proc_ms=", snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 1.0))
	if OS.get_cmdline_user_args().has("--hb"):
		_hb_bisect(dt)
		return
	if hz_t > 70.0:
		print("HZ fine fps=", Engine.get_frames_per_second())
		get_tree().quit()


func _process(_dt: float) -> void:
	Titolo.giro(self)
	if OS.get_cmdline_user_args().has("--radurahitch"):
		_radura_hitch(_dt)
	if OS.get_cmdline_user_args().has("--sottoshot"):
		_sotto_shot()
	Tutorial.tick(self, _dt)
	if OS.get_cmdline_user_args().has("--cardrive"):
		Story.flags(self)[Story.ESCAPE_INTRO] = true      # se no parte la scena delle luci sul villaggio
		Story.runner_done = true
		_car_drive_test()
	if OS.get_cmdline_user_args().has("--worldaudit") and world_audit == null:
		world_audit = WorldAudit.new()
		world_audit.main = self
		add_child(world_audit)
	if OS.get_cmdline_user_args().has("--ufodestroy"):
		_ufo_destroy_test()
	if OS.get_cmdline_user_args().has("--ufoflight"):
		_ufo_flight_test()
	if OS.get_cmdline_user_args().has("--tutotest"):
		_tutorial_test()
	if mission_test_active and not mission_test_pending.is_empty() and state == "play" and area == "world":
		_mission_test_begin_pending()
	if side_scroll_active and state == "dying":
		if not _side_scroll_reset_temporal_clearing_after_death():
			_side_scroll_stop()
			state = "play"
			_mission_test_restore()
			say("TEST SIDE SCROLLING INTERROTTO")
	if _try_restart_temporal_clearing():
		return
	if state == "map":   # la mappa si scorre con il movimento (stick, croce, WASD)
		map_pan += Input.get_vector("move_left", "move_right", "move_up", "move_down") * _dt * (260.0 if map_zoom == 1 else 120.0)
	if OS.get_cmdline_user_args().has("--gateshot"):
		tgs += 1
		if OS.get_cmdline_user_args().has("--stairs"):
			if tgs == 20:
				for pr in props:
					if pr.kind == "stairs_top":
						print("STAIRS da=", pr.cell, " verso=", passages.get(pr.dest, "?"))
						use_stairs(pr)
						break
			if tgs == 70:
				print("STAIRS giocatore ora in cella ", Vector2i(floori(player.position.x / 16.0), floori(player.position.y / 16.0)), " stato=", state)
			if tgs == 75:
				var n_st := 0
				for pr in props:
					if pr.kind == "stairs_top":
						n_st += 1
				print("STAIRS totali=", n_st)
		if tgs == 6 and OS.get_cmdline_user_args().has("--edge"):
			for k in range(0, 140):
				var ec := Vector2i(int(285 - k * 1.2), int(10 + k * 0.7))
				if inb(ec) and is_floor(ec) and outside[idx(ec)] == 0:
					player.position = cell_pos(ec + Vector2i(1, 0))
					break
		elif tgs == 6 and (OS.get_cmdline_user_args().has("--archive") or OS.get_cmdline_user_args().has("--sana") or OS.get_cmdline_user_args().has("--archive-in")):
			var want := "int|sanatorium" if OS.get_cmdline_user_args().has("--sana") else "int|archive"
			for d in doors:
				if str(d["dest"]).begins_with(want):
					if OS.get_cmdline_user_args().has("--archive-in"):
						returns[d["dest"]] = d["cell"]
						change_area(d["dest"])
					else:
						player.position = d["pos"] + Vector2(0, 14)
					print("LM porta ", d["dest"], " blocco=", door_lock_msg(str(d["dest"])))
					break
		elif tgs == 6 and OS.get_cmdline_user_args().has("--cloister"):
			player.position = cell_pos(SEEDS[4] + Vector2i(16, 10) + Vector2i(0, 8))
		elif tgs == 6 and OS.get_cmdline_user_args().has("--stairs"):
			for pr in props:
				if pr.kind == "stairs_top":
					player.position = cell_pos(pr.cell + Vector2i(1, 3))
					print("STAIRS partner=", passages.get(pr.dest, "?"))
					break
		elif tgs == 6 and OS.get_cmdline_user_args().has("--dist"):
			player.position = cell_pos(SEEDS[6] + Vector2i(-10, 1))
		elif tgs == 6 and gate_cell.has("g_cat"):
			player.position = cell_pos(gate_cell["g_cat"] + Vector2i(-3, 0))
	if OS.get_cmdline_user_args().has("--relictest"):
		tgs += 1
		if tgs == 5:
			for rid in ["corvo", "cenere", "brace", "lanterna", "nodo", "catena", "moneta", "pietra", "corvo", "corvo"]:
				drop_loot(player.position + Vector2(randf_range(-30, 30), 18 + randf_range(0, 12)), {"k": "relic", "id": rid})
			print("RELIC base: hp=", player.max_hp, " vel=", snappedf(player.speed, 0.1))
		if tgs == 8:
			var got := 0
			for pr in props.duplicate():
				if pr.kind == "loot" and pr.item.get("k", "") == "relic":
					take_item(pr)
					got += 1
			print("RELIC raccolte=", got, " ", player.relics)
			print("RELIC dopo: hp=", player.max_hp, " vel=", snappedf(player.speed, 0.1))
			var sv := {"relics": player.relics}
			print("RELIC json=", JSON.stringify(sv))
			# prova effetti: uccisione e colpo
			for k2 in 5:
				spawn_enemy("skeleton", player.position + Vector2(24, 0))
			for en in enemies:
				en.awake = true
			print("RELIC nemici=", enemies.size())
		if tgs == 12:
			for en in enemies.duplicate():
				if en.position.distance_to(player.position) < 60.0:
					player.on_hit(en, 20.0, {"a": []})
					en.hurt(9999.0, Vector2.RIGHT, 0.0, false)
		if tgs == 40:
			print("RELIC dopo uccisioni: kills=", player.kills, " hp=", int(player.hp), " nemici=", enemies.size())
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--d0test"):
		tgs += 1
		if tgs == 5:
			if area != "d0":
				build_area("d0")      # la prova riguarda le celle: parte da li' anche senza --startd0
				player.position = Vector2(center(rooms[0])) * Game.TS + Vector2(8, 36)
			print("D0 area=", area, " stato=", state, " obiettivo=", objective(), " nemici=", enemies.size(), " boss=", boss_kind)
			state = "play"
			var ex: Prop = null
			for pr in props:
				if pr.kind == "portal" and pr.dest == "world":
					ex = pr
			interact(ex)
			print("D0 uscita senza boss: area=", area, " msg=", msg)
			persist["bosses"]["boss_jailer"] = true
			interact(ex)
		if tgs == 60:
			var pc := Vector2i(floori(player.position.x / 16.0), floori(player.position.y / 16.0))
			print("D0 dopo boss: area=", area, " cella=", pc, " ingresso=", ENTR["d0"], " obiettivo=", objective())
			player.relics = {"corvo": 2, "pietra": 1}
			player.souls = 120
			game_over(false)
			print("D0 morte: macchia=", stain_data.get("relics", {}), " relics ora=", player.relics)
			death_t = 0.0
		if tgs == 75:
			respawn()
			print("D0 respawn: area=", area, " msg=", msg)
			if stain != null:      # rinascendo dove si e' caduti la macchia puo' essere gia' stata raccolta
				stain.position = player.position
		if tgs == 90:
			print("D0 recupero: relics=", player.relics, " istanti=", player.souls)
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--arenatest"):
		tgs += 1
		var ai := 0
		for ua in OS.get_cmdline_user_args():
			if ua.begins_with("--arena="):
				ai = int(ua.substr(8))
		if tgs == 5:
			print("ARENA totali=", arenas.size(), " ", arenas.map(func(x): return x["def"]["id"]))
			if ai >= arenas.size():
				get_tree().quit()
				return
			var a0: Dictionary = arenas[ai]
			player.max_hp = 99999.0
			player.hp = 99999.0
			player.position = a0["pos"] + Vector2(0, 30)
			if a0["def"]["mode"] == "bell":
				for pr in props:
					if pr.kind == "bell":
						interact(pr)
			print("ARENA ", a0["def"]["id"], " centro=", a0["center"], " pos=", a0["pos"])
		if tgs > 5 and tgs % 10 == 0 and ai < arenas.size():
			var a1: Dictionary = arenas[ai]
			if not a1["active"] and not a1["done"] and a1["def"]["mode"] == "enter":
				player.position = a1["pos"]
			for e in (a1["alive"] as Array):
				if is_instance_valid(e):
					e.hurt(99999.0, Vector2.RIGHT, 0.0, false)
		if tgs == 1500 and ai < arenas.size():
			var a2: Dictionary = arenas[ai]
			var rel := 0
			var wp := 0
			for pr in props:
				if pr.kind == "loot":
					if pr.item.get("k", "") == "relic":
						rel += 1
					else:
						wp += 1
			print("ARENA risultato: fatta=", a2["done"], " ondata=", a2["wave"], " reliquie a terra=", rel, " armi/tomi=", wp, " persist=", persist["opened"].has("arena:" + str(a2["def"]["id"])))
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--runtest"):
		tgs += 1
		if tgs == 3:
			state = "play"
			player.max_hp = 600.0
			player.hp = 600.0
			run_test_base = player.position
			print("RUN inizio: stato=", state, " lv=", player.lv, " armi=", player.run_w, " pos=", Vector2i(player.position / 16.0))
		if state == "pick":
			choose(0)
		if tgs > 3 and tgs % 10 == 0 and state == "play":
			player.hp = player.max_hp
			# il giocatore si muove in cerchio, come in una partita vera
			player.position = run_test_base + Vector2(cos(tgs * 0.02), sin(tgs * 0.02)) * 40.0
		if tgs == 700:
			run_t = 900.0
		if tgs % 300 == 0:
			print("RUN f=", tgs, " t=", int(run_t), " lv=", player.lv, " nemici=", enemies.size(), " uccisi=", player.kills, " istanti=", run_souls_total, " armi=", player.run_w, " rk=", player.rk.size(), " boss=", run_boss_alive, " stage=", run_stage, " fps=", Engine.get_frames_per_second())
		if tgs == 2400 or state == "results":
			print("RUN fine: stato=", state, " risultato=", run_result)
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--spirittest"):
		tgs += 1
		if tgs == 3:
			state = "play"
			player.max_hp = 9999.0
			player.hp = 9999.0
			for k in ["reaper", "frost_mage", "abomination", "plague_doc", "berserker", "reaper"]:
				drop_shard(player.position + Vector2(10, 14), k)
			print("SPIRIT shard a terra=", props.filter(func(x): return x.kind == "loot").size())
		if tgs == 6:
			print("SPIRIT legate=", player.spirits.map(func(x): return str(x["k"]) + ":" + str(x["lv"])), " nodi=", spirit_nodes.size())
			for i in 12:
				spawn_enemy("skeleton", player.position + Vector2.from_angle(i * 0.52) * 70.0, 1.0, false, Color.WHITE)
			for en in enemies:
				en.awake = true
		if tgs == 12:
			player.dash_t = 0.2
			player.inv = 0.2
			player.hurt(10.0, Vector2.RIGHT)
			print("SPIRIT riposta cd=", snappedf(player.riposta_cd, 0.1))
		if tgs == 240:
			print("SPIRIT nemici rimasti=", enemies.size(), " uccisi=", player.kills)
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--forgetest"):
		tgs += 1
		if tgs == 3:
			state = "play"
			for k in MAT_ORDER:
				player.mats[k] = 999
			var d0 := player.dmg()
			var hp0 := player.max_hp
			# tutte le combinazioni d'arma: quante sono?
			var combos := 1
			for t in 4:
				var c := 1
				for sl in Forge.slots(t):
					c *= (sl[1] as Array).size()
				print("FORGE scheda ", Forge.TABS[t], " combinazioni=", c)
				combos *= c
			# forgia un'arma a caso per famiglia
			craft_tab = 0
			for i in 7:
				craft_vals[0] = [i, randi() % 4, randi() % 4, randi() % 8, 1 + randi() % 5]
				craft_make()
				var w: Dictionary = player.weapon()
				print("FORGE arma: ", Rpg.wname(w), " r=", w["r"], " b=", snappedf(float(w["b"]), 0.01), " mods=", w.get("mods", {}), " a=", w["a"], " danno=", snappedf(player.dmg(), 0.1))
			# modifiche ripetute
			craft_tab = 1
			for op in [0, 0, 1, 2, 3, 4, 5, 5, 6]:
				craft_vals[1] = [op, randi() % 7]
				craft_make()
			var wm: Dictionary = player.weapon()
			print("FORGE dopo 9 modifiche: ", Rpg.wdesc(wm), " u=", wm.get("u", 0), " costo x", Forge.mod_cost_mult(wm))
			# armatura completa
			craft_tab = 2
			for pc in 3:
				craft_vals[2] = [pc, randi() % 4, randi() % 8, 3 + randi() % 3]
				craft_make()
			player.apply_stats()
			print("FORGE armatura: ", player.armor.keys(), " difesa=", snappedf(player.arm("df"), 0.01), " vita ", hp0, ">", player.max_hp, " spine=", snappedf(player.arm("th"), 0.01))
			# pozioni
			craft_tab = 3
			craft_vals[3] = [0, 6, 6, 2]   # infuso di carne x2
			craft_make()
			craft_make()
			craft_vals[3] = [2, 1, 3, 1]
			craft_make()
			print("FORGE borsa: ", item_ids(), " nomi=", item_ids().map(func(x): return item_name(x)))
			player.hp = player.max_hp * 0.5
			player.item_sel = item_ids().find("b:erba:carne,carne:3") if item_ids().has("b:erba:carne,carne:3") else 0
			var dd := player.dmg()
			item_use()
			print("FORGE pozione usata: vita=", int(player.hp), "/", int(player.max_hp), " buffs=", player.buffs, " bval=", player.bval, " danno ", snappedf(dd, 0.1), ">", snappedf(player.dmg(), 0.1))
			# salvataggio: le armi create e l'armatura sopravvivono al JSON
			var js: Variant = JSON.parse_string(JSON.stringify({"w": player.wslots, "a": player.armor}))
			var w2 := Rpg.clean(js["w"][player.wcur])
			print("FORGE json arma: ", Rpg.wname(w2), " mods=", w2.get("mods", {}), " u=", w2.get("u", 0))
			print("FORGE danno iniziale ", snappedf(d0, 0.1), " totale combinazioni (prodotto) ~", combos)
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--invtest"):
		tgs += 1
		if tgs == 3:
			state = "play"
			player.lv = 30      # la forgia chiede il livello per qualita' e additivi: qui si prova l'inventario
			for k in MAT_ORDER:
				player.mats[k] = 200
			# forgia: due armi (la seconda va in borsa), armature (la seconda dello stesso pezzo in borsa), pozioni
			craft_tab = 0
			craft_vals[0] = [1, 0, 2, 1, 4]
			craft_make()
			craft_vals[0] = [4, 1, 1, 7, 5]
			craft_make()
			craft_vals[0] = [3, 0, 3, 0, 3]
			craft_make()
			craft_tab = 2
			for v in [[0, 2, 1, 3], [1, 1, 1, 4], [2, 0, 7, 4], [0, 0, 2, 2]]:
				craft_vals[2] = v
				craft_make()
			craft_tab = 3
			for v in [[1, 6, 6, 3], [2, 2, 0, 2], [0, 0, 0, 2], [3, 5, 0, 1], [0, 4, 4, 1]]:
				craft_vals[3] = v
				craft_make()
			for rid in ["pietra", "brace", "catena", "lanterna", "moneta"]:
				relic_gain(rid, 1)
			print("INV dopo forgia: armi=", player.wslots.map(func(w): return Rpg.wname(w) if w != null else "-"), " borsa=", player.bag.size(), " usate=", player.bag_used(), "/36 cintura=", player.belt, " reliquie indossate=", player.relic_eq)
			print("INV rl(moneta) senza indossarla=", player.rl("moneta"), " rl(pietra)=", player.rl("pietra"))
			inv_toggle()
			var lst := inv_list(0)
			print("INV voci TUTTO=", lst.size(), " tipi=", lst.map(func(e): return e["k"]))
			# equipaggia la prima arma in borsa
			inv_tab = 1
			inv_cell = 0
			var d0 := player.dmg()
			var w_before := Rpg.wname(player.weapon())
			inv_action("equip")
			print("INV equip arma: ", w_before, " -> ", Rpg.wname(player.weapon()), " danno ", snappedf(d0, 0.1), ">", snappedf(player.dmg(), 0.1), " borsa armi=", inv_list(1).size())
			# armatura: scambio con quella indossata
			inv_tab = 2
			inv_cell = 0
			var df0 := player.arm("df")
			print("INV confronto armatura: ", inv_compare(inv_list(2)[0]))
			inv_action("equip")
			print("INV equip armatura: difesa ", snappedf(df0, 0.01), ">", snappedf(player.arm("df"), 0.01))
			# reliquie: la quarta non entra
			inv_tab = 5
			inv_cell = inv_list(5).map(func(e): return e["id"]).find("moneta")
			inv_action("equip")
			print("INV 4a reliquia: indossate=", player.relic_eq, " msg=", msg)
			inv_cell = 0
			inv_action("equip")   # toglie la prima
			inv_cell = inv_list(5).map(func(e): return e["id"]).find("moneta")
			inv_action("equip")
			print("INV scambio reliquia: indossate=", player.relic_eq, " rl(moneta)=", player.rl("moneta"))
			# cintura: la quinta pozione non entra
			inv_tab = 3
			print("INV pozioni=", inv_list(3).map(func(e): return [e["id"], e["eq"]]), " cintura=", player.belt)
			# smonta un'armatura in borsa
			inv_tab = 2
			inv_cell = 0
			var m0 := player.mats.duplicate()
			print("INV smonta prevede: ", salvage_of(inv_list(2)[0]))
			inv_action("smonta")
			var gained := {}
			for k in player.mats:
				if int(player.mats[k]) != int(m0.get(k, 0)):
					gained[k] = int(player.mats[k]) - int(m0.get(k, 0))
			print("INV smontato: ", gained, " msg=", msg)
			# getta: serve la conferma
			inv_tab = 1
			inv_cell = 0
			var nb := player.bag.size()
			inv_action("getta")
			var nb1 := player.bag.size()
			inv_action("getta")
			print("INV getta: borsa ", nb, " > dopo 1 pressione ", nb1, " > dopo 2 ", player.bag.size())
			# riempi la borsa e prova a raccogliere
			while player.bag_free() > 0:
				player.bag.append({"k": "w", "w": Rpg.make_weapon(0)})
			var pr := Prop.new()
			pr.item = Rpg.make_weapon(1)
			props.append(pr)
			take_item(pr)
			print("INV borsa piena: usate=", player.bag_used(), " msg=", msg, " ancora a terra=", props.has(pr))
			# salvataggio: borsa, cintura e reliquie sopravvivono al JSON
			var js: Variant = JSON.parse_string(JSON.stringify({"bag": player.bag, "belt": player.belt, "relic_eq": player.relic_eq}))
			print("INV json: borsa=", (js["bag"] as Array).size(), " cintura=", js["belt"], " reliquie=", js["relic_eq"])
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--foestest") or OS.get_cmdline_user_args().has("--foesshot"):
		tgs += 1
		if tgs == 3:
			state = "play"
			player.max_hp = 99999.0
			player.hp = 99999.0
			var kinds := ["goblin", "goblin_archer", "goblin_shaman", "kobold", "orc", "troll", "ogre", "harpy", "lizardman", "orc_warlord", "goblin_boss", "troll_frost"]
			for aa in OS.get_cmdline_user_args():      # --foesquali=abomination,orc: solo questi
				if aa.begins_with("--foesquali="):
					kinds.assign(aa.substr(12).split(","))
			for i in kinds.size():
				var e := spawn_enemy(kinds[i], player.position + Vector2.from_angle(TAU * i / kinds.size()) * 70.0, 1.0, false, Color.WHITE)
				e.awake = true
				e.set_process(true)
			print("FOES comparsi=", kinds.size())
		if tgs == 60:
			for e in enemies:
				if e.kind == "troll":
					e.hurt(60.0, Vector2.UP, 0.0)
					print("FOES troll colpito hp=", int(e.hp), "/", int(e.max_hp))
		if tgs == 700:
			for e in enemies:
				if e.kind == "troll":
					print("FOES troll dopo ", snappedf(e.t - e.last_hit_t, 0.1), "s senza colpi hp=", int(e.hp))
			print("FOES vivi=", enemies.size(), " danno al giocatore=", int(99999 - player.hp))
			if not OS.get_cmdline_user_args().has("--foesshot"):
				get_tree().quit()
	if OS.get_cmdline_user_args().has("--beastshot"):
		tgs += 1
		if tgs == 3:
			state = "play"
			for k in ["rat", "goblin", "goblin_archer", "kobold", "skeleton", "zombie", "ghoul", "wolf", "troll", "orc", "harpy", "knight_fallen", "boss_jailer", "boss_campanaro"]:
				beast_note(k)
				for i in randi_range(1, 30):
					beast_note(k, true)
			for i in Bestiary.ENTRIES.size():
				if Bestiary.ENTRIES[i][0] == "troll":
					beast_sel = i
			open_bestiary()
			print("BEAST schede=", persist["bestiary"].size(), " stato=", state, " voci=", Bestiary.ENTRIES.size())
			for en in Bestiary.ENTRIES:
				if Bestiary.stats(en[0]).is_empty():
					print("BEAST senza dati: ", en[0])
	if OS.get_cmdline_user_args().has("--aoeshot"):
		tgs += 1
		if tgs == 3:
			state = "play"
			player.max_hp = 99999.0
			player.hp = 99999.0
			spawn_hazard(player.position + Vector2(-80, 0), 32.0, 1.2, 0.15, 1.0, 0.0, Color(0.9, 0.3, 0.2))
			spawn_hazard(player.position + Vector2(80, 0), 28.0, 0.3, 4.0, 0.1, 0.5, Color(0.4, 0.9, 0.3))
			spawn_hazard(player.position + Vector2(0, -70), 44.0, 0.6, 0.15, 1.0, 0.0, Color(0.5, 0.9, 1.0))
		if tgs == 20 or tgs == 21:
			player.mana = 999.0
			player.spells = ["nova", "gelo"]
			player.spell_cd = [0.0, 0.0, 0.0]
			player.cast(0)
			print("AOE mana=", int(player.mana), " cd=", player.spell_cd, " shock=", fx.get_children().filter(func(x): return x is Hazard.Shock).size(), " drink=", player.drink_t, " dash=", player.dash_t, " heavy=", player.heavy_t)
	if OS.get_cmdline_user_args().has("--segnishot"):
		tgs += 1
		if tgs == 3:
			state = "play"
			player.max_hp = 99999.0
			player.hp = 99999.0
			var cs := [Color(0.9, 0.3, 0.2), Color(0.8, 0.1, 0.2), Color(1.0, 0.5, 0.2), Color(0.5, 0.9, 1.0), Color(0.6, 0.85, 1.0), Color(0.4, 0.9, 0.3), Color(0.7, 0.35, 1.0)]
			for i in cs.size():
				spawn_hazard(player.position + Vector2(-96 + (i % 4) * 64, -40 + (i / 4) * 80), 28.0, 60.0, 0.15, 0.0, 0.0, cs[i])
		if tgs == 150:
			get_viewport().get_texture().get_image().save_png("user://segni.png")
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--optsnap") and Engine.get_process_frames() == 60:
		state = "options"
		settings["auto_fire"] = true
	if OS.get_cmdline_user_args().has("--snap") and Engine.get_process_frames() == 90:
		get_viewport().get_texture().get_image().save_png("user://snap.png")
		print("SNAP ", get_viewport().get_visible_rect().size)
		get_tree().quit()
	if OS.get_cmdline_user_args().has("--locktest"):
		tgs += 1
		if tgs == 3:
			state = "play"
			settings["aim_manual"] = true
			settings["aim_manual_pad"] = true
			player.max_hp = 99999.0
			player.hp = 99999.0
			for i in 3:
				var e := spawn_enemy("goblin", player.position + Vector2(40 + i * 30, 0), 1.0, false, Color.WHITE)
				e.awake = true
		if tgs == 5:
			var seq: Array = []
			for k in 4:
				player.cycle_lock()
				seq.append(int(player.lock.position.distance_to(player.position)) if player.lock != null else -1)
			print("LOCK distanze in ordine=", seq, " face verso bersaglio=", player.face.dot((player.lock.position - player.position).normalized()) > 0.9 if player.lock else false)
		if tgs == 8:
			print("LOCK face=", snappedf(player.face.dot((player.lock.position - player.position).normalized()), 0.01), " zoom tasto=", InputMap.action_get_events("zoom").size(), " lock tasto=", InputMap.action_get_events("lock").size())
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--difftest"):
		tgs += 1
		if tgs == 3:
			for lv in [1, 5, 10, 15]:
				player.lv = lv
				var tot := 0
				var pres := 0
				for k in spawn_buckets:
					for e in spawn_buckets[k]:
						tot += 1
						pres += int(spawn_present(e))
				var g := spawn_enemy("goblin", player.position, 1.0, false, Color.WHITE)
				print("DIFF lv=", lv, " nemici presenti=", pres, "/", tot, " ferocia=", snappedf(ferocity(false), 0.01), " goblin vel=", int(g.speed), " danno=", snappedf(g.dmg, 0.1))
				enemies.erase(g)
				g.queue_free()
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--maptest"):
		tgs += 1
		if tgs == 3:
			state = "play"
			# esplora un po' di mondo: attorno al villaggio, verso il cimitero e la cattedrale
			for pt in [SEEDS[0], SEEDS[1], ENTR["d7"], ENTR["d1"]]:
				for dy in range(-30, 31):
					for dx in range(-30, 31):
						var c: Vector2i = pt + Vector2i(dx, dy)
						if inb(c) and dx * dx + dy * dy < 900 and seen[idx(c)] == 0:
							seen[idx(c)] = 1
							mm_img.set_pixelv(c, mm_color(c))
			mm_tex.update(mm_img)
			var n0 := 0
			for v in seen:
				n0 += int(v != 0)
			# salvataggio e ricarica dell'esplorazione
			var b64 := Marshalls.raw_to_base64(seen.compress(FileAccess.COMPRESSION_DEFLATE))
			load_seen({"seen": b64})
			var n1 := 0
			for v in seen_load:
				n1 += int(v != 0)
			seen_load = PackedByteArray()
			print("MAP esplorate=", n0, " dopo ricarica=", n1, " byte salvati=", b64.length(), " bersagli=", obj_targets().map(func(x): return str(x["n"])))
			open_map()
			print("MAP stato=", state)
		if tgs == 20:
			map_zoom = 1
		if tgs == 21:
			print("MAP zoom=", map_zoom)
		if tgs == 40 and not OS.get_cmdline_user_args().has("--shot"):
			get_tree().quit()
	if OS.get_cmdline_user_args().size() > 0 and str(OS.get_cmdline_user_args()[0]).begins_with("--gs="):
		# debug: salva il terreno a tessere 480x270 attorno a una cella (--gs=cx,cy,colonne,righe), per ricomporlo in Python
		tgs += 1
		var gs := PackedStringArray(["144", "592", "3", "3"])
		for arg in OS.get_cmdline_user_args():
			if str(arg).begins_with("--gs="):
				gs = str(arg).substr(5).split(",")
		var gcols := int(gs[2])
		var grows := int(gs[3])
		if tgs == 3:
			state = "play"
			ground_only = true
			ensure_area(cell_pos(Vector2i(int(gs[0]), int(gs[1]))), 3)
			if gs.size() > 4 and gs[4] == "all":
				# scena completa (oggetti e vegetazione) senza personaggi, nemici, luci e interfaccia
				for en in enemies:
					en.visible = false
				for vv in villagers:
					vv.visible = false
				for cr in critters:
					cr.visible = false
				player.visible = false
				for pl2 in get_tree().root.find_children("*", "PointLight2D", true, false):
					(pl2 as PointLight2D).enabled = false
			else:
				ents.visible = false
			fx.visible = false
			if fog_rect != null:
				fog_rect.visible = false
				fog_rect.set_process(false)
			for ch in get_children():
				if ch is CanvasLayer:
					ch.visible = false
		if tgs >= 8 and (tgs - 8) % 8 == 0:
			var gi := (tgs - 8) / 8
			if gi > 0 and gi <= gcols * grows:
				var prev := gi - 1
				get_viewport().get_texture().get_image().save_png("user://gs_%d_%d.png" % [prev / gcols, prev % gcols])
			if gi >= gcols * grows:
				get_tree().quit()
			else:
				var c0 := cell_pos(Vector2i(int(gs[0]), int(gs[1])))
				var gp := c0 + Vector2((gi % gcols - (gcols - 1) * 0.5) * 448.0, (gi / gcols - (grows - 1) * 0.5) * 240.0)
				player.position = gp
				player.cam.reset_smoothing()
				print("GS tile ", gi / gcols, ",", gi % gcols, " centro=", gp)
	if OS.get_cmdline_user_args().has("--cathshot"):
		tgs += 1
		if tgs == 3:
			state = "play"
			var g: Vector2i = ENTR["d7"]
			ensure_area(cell_pos(g), 3)
			player.position = cell_pos(g + Vector2i(26, -14))
			for arg in OS.get_cmdline_user_args():
				if arg.begins_with("--seed="):
					var sd: Vector2i = SEEDS[int(arg.substr(7))]
					ensure_area(cell_pos(sd), 3)
					player.position = cell_pos(sd + Vector2i(8, 9))
			if OS.get_cmdline_user_args().has("--vil"):
				ensure_area(cell_pos(SEEDS[0]), 3)
				player.position = cell_pos(SEEDS[0] + Vector2i(5, 7))
				for arg in OS.get_cmdline_user_args():
					if arg.begins_with("--off="):
						var xy := arg.substr(6).split(",")
						player.position = cell_pos(SEEDS[0] + Vector2i(int(xy[0]), int(xy[1])))
			player.cam.reset_smoothing()
			player.zmode = 0
			print("CATH ingresso=", g, " cattedrale=", world_has_cathedral, " villaggio=", SEEDS[0])
	if OS.get_cmdline_user_args().has("--invshot"):
		tgs += 1
		if tgs == 3:
			state = "play"
			for k in MAT_ORDER:
				player.mats[k] = 60
			craft_tab = 0
			for v in [[1, 0, 2, 1, 4], [4, 1, 1, 7, 5], [3, 0, 3, 0, 3], [5, 2, 0, 5, 3]]:
				craft_vals[0] = v
				craft_make()
			craft_tab = 2
			for v in [[0, 2, 1, 3], [1, 1, 1, 4], [2, 0, 7, 4], [0, 0, 2, 2]]:
				craft_vals[2] = v
				craft_make()
			craft_tab = 3
			for v in [[1, 6, 6, 3], [2, 2, 0, 2], [0, 0, 0, 2], [3, 5, 0, 1], [0, 4, 4, 1]]:
				craft_vals[3] = v
				craft_make()
			for rid in ["pietra", "brace", "catena", "lanterna", "moneta"]:
				relic_gain(rid, 1)
			player.apply_stats()
			inv_toggle()
			inv_cell = 3
	if OS.get_cmdline_user_args().has("--uishot"):
		tgs += 1
		if tgs == 3:
			state = "play"
			for rid in ["pietra", "brace", "catena", "lanterna", "moneta"]:
				player.relics[rid] = 1 + randi() % 2
			for k in MAT_ORDER:
				player.mats[k] = randi_range(1, 9)
			add_item("arrosto", 2)
			add_item("infuso", 1)
			player.buffs["forza"] = 90.0
			bind_spirit(str(Spirit.DATA.keys()[0]))
		if tgs == 40:
			player.mats["legna"] = int(player.mats["legna"]) + 2
			player.relics["nodo"] = 1
			say("SCRIGNO: 64 ISTANTI, 2 LEGNA, 3 OSSO, ARROSTO")
		if tgs == 45 and OS.get_cmdline_user_args().has("--forgeshot"):
			for k in MAT_ORDER:
				player.mats[k] = randi_range(2, 14)
			craft_tab = int(OS.get_cmdline_user_args()[-1]) if OS.get_cmdline_user_args()[-1].is_valid_int() else 0
			craft_row = 2
			craft_vals[0] = [1, 0, 2, 1, 3]
			state = "craft"
		if tgs == 50 and OS.get_cmdline_user_args().has("--chests"):
			var cnt := 0
			for pr in props:
				if pr.kind == "chest":
					cnt += 1
			print("CHEST scrigni nel mondo caricato=", cnt)
			var c0 := Vector2i(floori(player.position.x / Game.TS), floori(player.position.y / Game.TS))
			for rr in [false, true, false]:
				var ch := add_prop("chest", free_spot(c0 + Vector2i(3, 0), Vector2i(1, 1)))
				ch.rare = rr
				chest_loot(ch)
				print("CHEST prezioso=", rr, " msg=", msg)
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--lvtest"):
		tgs += 1
		if tgs == 3:
			state = "play"
			player.souls = 5000
			var lv0 := player.lv
			var fires: Array = props.filter(func(x): return x.kind == "bonfire")
			interact(fires[0])
			print("LV falo: stato=", state, " lv=", lv0)
			try_level_up()
			print("LV dopo try: stato=", state, " scelte=", picks.size())
			if OS.get_cmdline_user_args().has("--shot"):
				get_tree().create_timer(2.5).timeout.connect(func():
					try_level_up()
					pick_sel = 3)
				return
			choose(0)
			print("LV dopo scelta: lv=", player.lv, " istanti=", player.souls, " stato=", state, " costo prossimo=", Upgrades.cost(player.lv))
			var d0 := player.dmg()
			var h0 := player.max_hp
			player.souls = 999999
			for k in 6:
				try_level_up()
				choose(2)   # forza
			print("ATTR ", player.attr, " vita ", h0, ">", player.max_hp, " danno ", d0, ">", player.dmg(), " stato=", state, " scelte=", picks.size())
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--aitest"):
		tgs += 1
		if tgs == 3:
			state = "play"
			player.max_hp = 99999.0
			player.hp = 99999.0
			player.inv = 0.0
			for e in enemies.duplicate():
				enemies.erase(e)
				e.queue_free()
			var kinds := ["skeleton", "wolf", "cultist", "gargoyle", "ooze"]
			for ua in OS.get_cmdline_user_args():
				if ua.begins_with("--kinds="):
					kinds = ua.substr(8).split(",")
			for i in kinds.size():
				var e2 := spawn_enemy(kinds[i], player.position + Vector2.from_angle(i * TAU / kinds.size() + 0.3) * 110.0, 1.0, false, Color.WHITE)
				e2.hp = 5000.0
				e2.max_hp = 5000.0
				e2.awake = true
				e2.set_process(true)
				ai_stats[kinds[i]] = {"att": 0, "rec": 0, "tel_prev": false, "rec_prev": false, "dmg": 0.0}
			ai_hp = player.hp
		if tgs > 3:
			player.inv = 0.0
			player.position = ai_base
			for e3 in enemies:
				if ai_stats.has(e3.kind):
					var st: Dictionary = ai_stats[e3.kind]
					var tl: bool = e3.tel > 0.0
					if tl and not st["tel_prev"]:
						st["att"] += 1
					st["tel_prev"] = tl
					var rc: bool = e3.recover_t > 0.0
					if rc and not st["rec_prev"]:
						st["rec"] += 1
					st["rec_prev"] = rc
			ai_stats["_dmg"] = ai_hp - player.hp
		if tgs == 3:
			ai_base = player.position
		if tgs == 1200:
			print("AI danno subito=", ai_stats.get("_dmg"))
			for k in ai_stats:
				if k != "_dmg":
					print("AI ", k, " attacchi=", ai_stats[k]["att"], " finestre di recupero=", ai_stats[k]["rec"])
			var oz := 0
			for e4 in enemies:
				if e4.kind == "ooze_small":
					oz += 1
			var ob: Enemy = null
			for e5 in enemies:
				if e5.kind == "ooze":
					ob = e5
			if ob != null:
				ob.hurt(99999.0, Vector2.RIGHT, 0.0, false)
			print("AI ooze_small prima=", oz)
		if tgs == 1230:
			var oz2 := 0
			for e6 in enemies:
				if e6.kind == "ooze_small":
					oz2 += 1
			print("AI ooze_small dopo la morte dell'ooze=", oz2)
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--bosstest"):
		tgs += 1
		if tgs == 3:
			state = "play"
			player.max_hp = 99999.0
			player.hp = 99999.0
			for e in enemies.duplicate():
				enemies.erase(e)
				e.queue_free()
			var bk := "boss_wraith"
			for ua in OS.get_cmdline_user_args():
				if ua.begins_with("--boss="):
					bk = ua.substr(7)
			var b := spawn_enemy(bk, player.position + Vector2(90, 0), 1.0, false, Color.WHITE)
			b.awake = true
			b.set_process(true)
			b.hp = 3000.0
			b.max_hp = 3000.0
			ai_base = player.position
		if tgs > 3:
			player.position = ai_base
			player.inv = 0.0
			for e in enemies:
				if e.is_boss:
					if tgs == 300:
						e.hp = e.max_hp * 0.5
					if tgs == 700:
						e.hp = e.max_hp * 0.2
					if tgs % 200 == 0:
						print("BOSS f=", tgs, " fase=", e.phase_n, " pattern visti=", e.pat_seen, " nemici=", enemies.size())
		if tgs == 1100:
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--parrytest"):
		tgs += 1
		if tgs == 3:
			state = "play"
			player.max_hp = 500.0
			player.hp = 500.0
			var e := spawn_enemy("skeleton", player.position + Vector2(20, 0), 1.0, false, Color.WHITE)
			e.awake = true
			ai_base = player.position
			# senza parata
			var hp0 := player.hp
			player.inv = 0.0
			e._hit_target(player, Vector2.RIGHT, 0.0)
			print("PARRY senza parata: danno=", snappedf(hp0 - player.hp, 0.1), " recover=", e.recover_t)
			player.inv = 0.0
			player.hp = 500.0
			player.parry_t = 0.2
			e.tel = 0.4
			e.lunge = 0.2
			hp0 = player.hp
			e._hit_target(player, Vector2.RIGHT, 0.0)
			print("PARRY con parata: danno=", snappedf(hp0 - player.hp, 0.1), " recover=", e.recover_t, " stun=", e.stun, " tel=", e.tel, " lunge=", e.lunge)
			player.parry_t = 0.0
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--echotest"):
		# echi del Cronotone: arrivo, registro, figure, battute, notte, ripristino
		tgs += 1
		if tgs == 3:
			state = "play"
			player.max_hp = 99999.0
			player.hp = 99999.0
			print("ECHO area=", area, " abitanti=", villagers.size())
			persist["echoes"] = []
			for id in Echoes.DEFS:
				Echoes.arrive(self, str(id), player.position + Vector2(30, 0))
			var ec := villagers.filter(func(x): return x.echo)
			print("ECHO arrivati=", ec.size(), "/", Echoes.DEFS.size(), " registro=", Echoes.registry(self).size())
			var seen_ln := {}
			for v in ec:
				for i in 12:
					seen_ln[str(v.chat_line())] = true
				print("ECHO ", v.role, " nome=", v.nm, " disegno=", Disegni.PAESANI.get(v.role, "?"), " scena=", ResourceLoader.exists("res://scenes/personaggi/%s.tscn" % Disegni.PAESANI.get(v.role, "?")))
			print("ECHO battute diverse=", seen_ln.size())
			var r0 := {"cls": "use", "id": "fumo"}
			var got := 0
			var reg_keep: Array = (persist["echoes"] as Array).duplicate(true)
			for i in 2000:
				persist["echoes"] = []
				if str(Echoes.maybe(self, r0)["cls"]) == "echo":
					got += 1
			persist["echoes"] = reg_keep
			print("ECHO su 2000 evocazioni (registro vuoto): ", got, " (attesi circa 120)")
			player.position = (ec[0] as Villager).position + Vector2(8, 10)
			day_t = 0.9
		if tgs == 80:
			var ec2 := villagers.filter(func(x): return x.echo)
			print("ECHO notte: luce=", snappedf(day_light(), 0.01), " visibili=", ec2.filter(func(x): return x.visible).size(), "/", ec2.size(), " in giro=", ec2.filter(func(x): return x.state == "work").size())
			interact(ec2[0])
			print("ECHO dialogo di notte: ", dlg.get("head", ""), " | ", dlg.get("text", ""))
			state = "play"
			for v in ec2:
				villagers.erase(v)
				v.queue_free()
			Echoes.restore(self)
			print("ECHO dopo restore=", villagers.filter(func(x): return x.echo).size())
			# dalla Guida galattica: lastre ed enigma del 42
			var lastre := props.filter(func(x): return x.kind == "npc" and x.npc_id == "scritta")
			var pens := props.filter(func(x): return x.kind == "npc" and x.npc_id == "pensiero")
			print("GUIDA lastre=", lastre.size(), " pensiero=", pens.size())
			interact(lastre[0])
			print("GUIDA lastra: ", msg)
			interact(lastre[0])
			print("GUIDA lastra 2: ", msg)
			interact(pens[0])
			print("GUIDA domanda: stato=", state, " qs=", dlg.get("qs", ""), " opzioni=", dlg.get("opts", []))
			var s0 := player.souls
			var wrong_i := 0
			for i in (dlg["opts"] as Array).size():
				if str(dlg["opts"][i]) != "42":
					wrong_i = i
			dlg["sel"] = wrong_i
			dialog_confirm()
			print("GUIDA sbagliata: stato=", state, " risposta=", dlg.get("text", ""), " opzioni=", dlg.get("opts", []))
			dlg["sel"] = (dlg["opts"] as Array).find("42")
			dialog_confirm()
			print("GUIDA giusta: stato=", state, " istanti=+", player.souls - s0, " fatto=", persist["opened"].has(Guida.DONE_KEY), " msg=", msg)
			interact(pens[0])
			print("GUIDA seconda volta: stato=", state, " msg=", msg)
			# anomalia del giorno: il primo giorno e' normale, poi una a ogni alba, mai la stessa due volte di fila
			persist.erase("anom")
			persist.erase("anom_day")
			persist["day_n"] = 0
			Anomalie.last_t = -1.0
			day_t = 0.3
			Anomalie.tick(self)
			print("ANOM giorno 1: '", Anomalie.cur, "' (attesa vuota)")
			var prevn := ""
			var seen_an := {}
			var rep := false
			for d in 40:
				day_t = 0.9
				Anomalie.tick(self)
				day_t = 0.05
				Anomalie.tick(self)
				day_t = 0.3
				Anomalie.tick(self)
				seen_an[Anomalie.cur] = int(seen_an.get(Anomalie.cur, 0)) + 1
				if Anomalie.cur == prevn:
					rep = true
				prevn = Anomalie.cur
			print("ANOM 40 giorni: ", seen_an, " ripetuta di fila=", rep, " day_n=", persist["day_n"])
			persist["anom"] = "turbo"
			Anomalie.cur = "turbo"
			print("ANOM turbo: b_mv=", player.bv("b_mv"), " vel nemici x", Anomalie.enemy_speed(), " crono x", Anomalie.chrono_mult())
			persist["anom"] = "diluvio"
			Anomalie.cur = "diluvio"
			player.chrono = 0.0
			chrono_gain(10.0)
			print("ANOM diluvio: carica con +10 = ", player.chrono, " (attesa 30)")
			Anomalie.cur = ""
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--mentetest"):
		tgs += 1
		var guard: Villager = null
		var farmer: Villager = null
		for v in villagers:
			if v.region == 0 and v.role == "guardia" and guard == null:
				guard = v
			if v.region == 0 and v.role == "contadina" and v.qid == "" and farmer == null:
				farmer = v
		if tgs == 3 and not PaeseVivo.pronta(0):      # prima il paese dev'essere pronto (paese_vivo.gd)
			state = "play"
			day_t = 0.5
			player.position = cell_pos(SEEDS[0] + Vector2i(0, 4))
			player.hp = player.max_hp
			tgs = 2
		if tgs == 3:
			for v2: Villager in [guard, farmer]:
				PaeseVivo._in_giro(v2, PaeseVivo.posto(self, v2))
			state = "play"
			player.max_hp = 99999.0
			player.hp = 99999.0
			day_t = 0.5
			print("MENTE abitanti=", villagers.size(), " morti=", VillageMind.dead_count(self), " fiducia=", snappedf(VillageMind.trust(self), 0.01))
			player.position = guard.position + Vector2(140, 60)
			for p in 2:
				var e := spawn_enemy("goblin", guard.position + Vector2(60 + p * 8, 0), 1.0)
				e.awake = true
			var e2 := spawn_enemy("goblin", farmer.position + Vector2(50, 0), 1.0)
			e2.awake = true
		if tgs == 100:
			player.position = farmer.position + Vector2(90, 40)
			var e3 := spawn_enemy("goblin", farmer.position + Vector2(25, 0), 1.0)
			e3.awake = true
		if tgs in [30, 90, 130, 200]:
			print("MENTE t=", tgs, " guardia ", guard.state if guard else "-", " hp=", snappedf(guard.hp, 0.1) if guard else 0, " paura=", snappedf(guard.fear, 0.01) if guard else 0,
				" | contadina ", farmer.state if farmer else "-", " paura=", snappedf(farmer.fear, 0.01) if farmer else 0,
				" | area=", area, " svegli vicini=", enemies.filter(func(x): return is_instance_valid(x) and x.awake and x.position.distance_to(guard.position) < 120.0).size(), " nemici vivi=", enemies.filter(func(x): return is_instance_valid(x) and not x.dying).size())
		if tgs == 210:
			# morte definitiva: un contadino senza incarico
			var victim: Villager = null
			for v in villagers:
				if v.qid == "" and v.role == "contadino":
					victim = v
					break
			var vid := victim.vid
			victim.hurt(9999.0)
			print("MENTE caduto ", vid, " morti=", VillageMind.dead_count(self), " e' morto? ", VillageMind.is_dead(self, vid), " abitanti=", villagers.size())
			print("MENTE lutto: ", guard.mood_line() if guard else "-")
			print("MENTE guardia difende? ", VillageMind.defends(self, guard) if guard else false, " rally=", VillageMind.rally_px(self))
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--lifetest"):
		tgs += 1
		if tgs == 3:
			state = "play"
			player.max_hp = 99999.0
			player.hp = 99999.0
			var by := {}
			for c in critters:
				by[c.kind] = int(by.get(c.kind, 0)) + 1
			print("LIFE fauna=", critters.size(), " ", by)
			var bv := {}
			for v in villagers:
				bv[v.region] = int(bv.get(v.region, 0)) + 1
			print("LIFE abitanti=", villagers.size(), " ", bv)
			player.position = villagers[0].position + Vector2(10, 12)
			day_t = 0.5
		if tgs == 20:
			print("LIFE mezzogiorno: luce=", snappedf(day_light(), 0.01), " ", day_name(), " ", day_clock(), " ambiente=", cm.color)
			var near := 0
			for v in villagers:
				if v.visible:
					near += 1
			print("LIFE abitanti visibili=", near)
			interact(villagers[0])
			print("LIFE dialogo: ", msg)
			day_t = 0.8
		if tgs == 60:
			print("LIFE ora=", day_clock(), " luce=", snappedf(day_light(), 0.01), " abitanti rientrati=", villagers.filter(func(x): return x.state != "work").size(), "/", villagers.size())
		if tgs == 600:
			var inside := villagers.filter(func(x): return x.state == "inside").size()
			print("LIFE notte: dentro=", inside, "/", villagers.size(), " visibili=", villagers.filter(func(x): return x.visible).size(), " ambiente=", cm.color, " luce=", snappedf(day_light(), 0.01))
			var asleep := critters.filter(func(x): return not x.visible and not x.d["night"]).size()
			print("LIFE animali diurni a dormire=", asleep)
			day_t = 0.55
			set_weather("rain")
		if tgs == 700:
			print("LIFE pioggia: emit=", rain_fx.emitting, " neve=", snow_fx.emitting, " ambiente=", cm.color)
			# caccia: colpisco un cervo
			var dr: Critter = null
			for c in critters:
				if c.kind == "deer":
					dr = c
					break
			if dr != null:
				player.position = dr.position + Vector2(-14, 0)
				player.face = Vector2.RIGHT
				print("LIFE cervo hp=", dr.hp)
				dr.hurt(99.0, Vector2.RIGHT, 0.0)
				print("LIFE cervo ucciso: restano=", critters.size())
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--lifeshot"):
		tgs += 1
		if tgs == 3:
			state = "play"
			var mode := ""
			for ua in OS.get_cmdline_user_args():
				if ua.begins_with("--mode="):
					mode = ua.substr(7)
			if mode == "forest":
				for c in critters:
					if c.kind == "deer":
						player.position = c.position + Vector2(60, 20)
						break
				day_t = 0.5
			elif mode == "lineup":
				player.position = villagers[0].position + Vector2(0, 40)
				day_t = 0.5
				for i in mini(9, villagers.size()):
					villagers[i].position = player.position + Vector2(-64 + i * 16, -24)
					villagers[i].goal = villagers[i].position
					villagers[i].st_t = 99.0
			elif mode == "dialog":
				var vv: Villager = null
				for x in villagers:
					if x.qid != "" and x.role == "cacciatore" and x.region == 0:
						vv = x
				player.position = vv.position + Vector2(0, 14)
				day_t = 0.5
				interact(vv)
			elif mode == "camp" or mode == "hut":
				for pr in props:
					if pr.kind == "bonfire":
						var want_hut: bool = biome[idx(pr.cell)] in [2, 3, 5]
						if (mode == "hut") == want_hut:
							light_bonfire(pr)
							player.position = pr.position + Vector2(0, 30)
							break
				day_t = 0.78
			elif mode == "wild":
				var pth: Array = road_paths.get(0, [])
				var wc: Vector2i = pth[pth.size() / 2]
				ensure_area(cell_pos(wc), 2)
				player.position = cell_pos(wc)
				day_t = 0.5
			elif mode.begins_with("land:"):
				for sdc in SEEDS:
					ensure_area(cell_pos(sdc), 3)
				for pr in ents.get_children():
					if pr is Prop and str(pr.kind).begins_with(mode.substr(5)):
						player.position = pr.position + Vector2(pr.spr.texture.get_width() * 0.5, 24)
						break
				day_t = 0.5
			elif mode.begins_with("bio:"):
				var wb := int(mode.substr(4))
				var bc := Vector2i(-1, -1)
				var wk := 0
				for yy in range(10, Game.MH - 10):
					for xx in range(10, Game.MW - 10):
						var ii := yy * Game.MW + xx
						if biome[ii] == wb and reach[ii] == 1 and road[ii] == 0 and cobble[ii] == 0 and outside[ii] == 0 and (xx * 7 + yy * 13) % 997 == 0:
							bc = Vector2i(xx, yy)
							wk += 1
							if wk >= 3:
								break
					if wk >= 3:
						break
				ensure_area(cell_pos(bc), 2)
				player.position = cell_pos(bc)
				day_t = 0.5
			elif mode.begins_with("poi:"):
				var want := mode.substr(4)
				for po in pois:
					if po["type"] == want:
						var pc: Vector2i = po["cell"]
						ensure_area(cell_pos(pc), 2)
						player.position = cell_pos(pc + Vector2i(0, 7))
						break
				day_t = 0.5
			elif mode.begins_with("tpl:"):
				PoiData.ensure_loaded()
				var tt := PoiData.by_id(mode.substr(4))
				var tc: Vector2i = SEEDS[3] + Vector2i(-60, 70)
				ensure_area(cell_pos(tc), 2)
				build_poi({"id": 700, "type": tt["type"], "tpl": tt["id"], "cell": tc, "n": tt["name"]})
				player.position = cell_pos(tc + Vector2i(0, 8))
				day_t = 0.5
			elif mode == "rain":
				player.position = villagers[0].position + Vector2(0, 14)
				day_t = 0.45
				set_weather("rain")
			elif mode == "night":
				player.position = villagers[0].position + Vector2(0, 14)
				day_t = 0.02
			else:
				player.position = villagers[0].position + Vector2(0, 14)
				day_t = 0.55
			cm.color = Color(0.3, 0.3, 0.45)
	if OS.get_cmdline_user_args().has("--safetest"):
		tgs += 1
		if tgs == 5:
			var ds: Array = []
			for d in doors:
				ds.append(d["dest"])
			var safe_n := 0
			var safe_en := 0
			var wild_n := 0
			var wild_en := 0
			for dn in ds:
				var pr: PackedStringArray = str(dn).split("|")
				var is_safe: bool = pr[1] == "house" and in_settlement(Vector2i(int(pr[2]), int(pr[3])))
				build_area(dn)
				if is_safe:
					safe_n += 1
					safe_en += enemies.size()
				else:
					wild_n += 1
					wild_en += enemies.size()
			print("SAFE case del villaggio=", safe_n, " nemici dentro=", safe_en, " | altri edifici=", wild_n, " nemici dentro=", wild_en)
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--questtest"):
		tgs += 1
		if tgs == 3:
			state = "play"
			var types := {}
			for qid in quest_defs:
				var tp: String = quest_defs[qid]["type"]
				types[tp] = int(types.get(tp, 0)) + 1
			print("QUEST definite=", quest_defs.size(), " tipi=", types)
			for v in villagers:
				if v.qid != "":
					quest_accept(v.qid)
			print("QUEST esempi: ", quest_lines().slice(0, 6))
			# costruisco i luoghi coinvolti (come se il giocatore ci arrivasse)
			for qid in quest_defs:
				var d: Dictionary = quest_defs[qid]
				if d.has("poi_id"):
					ensure_area(cell_pos(pois[int(d["poi_id"])]["cell"]), 2)
			var items := 0
			for qid in quest_defs:
				var d2: Dictionary = quest_defs[qid]
				if d2["type"] == "fetch" or d2["type"] == "poi_fetch":
					var pr: Node = quest_items.get(qid)
					if pr != null and is_instance_valid(pr):
						items += 1
						interact(pr)
				elif d2["type"] == "poi_clear":
					for en in pois[int(d2["poi_id"])]["spawns"]:
						en["alive"] = false
				elif d2["type"] == "poi_find":
					persist["opened"]["poi:%d" % int(d2["poi_id"])] = true
				elif d2["type"] == "visit":
					for a2 in arenas:
						if a2["def"]["id"] == d2["target"]:
							player.position = a2["pos"]
			print("QUEST oggetti trovati=", items)
			quest_update()
			for i in 2:
				quest_event("hunt", "deer", false)
			var st_list := []
			for qid in quest_defs:
				st_list.append(quest_state(qid))
			print("QUEST stati=", st_list)
			var souls0 := player.souls
			for v in villagers:
				if v.qid != "" and quest_state(v.qid) == "ready":
					quest_claim(v.qid)
			print("QUEST consegnate: istanti +", player.souls - souls0)
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--dlgtest"):
		tgs += 1
		if tgs == 3:
			state = "play"
			var v: Villager = null
			for x in villagers:
				if x.qid != "" and x.role == "guardia":
					v = x
			player.position = v.position + Vector2(0, 14)
			day_t = 0.5
			interact(v)
			print("DLG stato=", state, " testa=", dlg["head"], " opzioni=", dlg["opts"], " quest=", quest_state(v.qid))
			dlg["sel"] = 1
			dialog_confirm()
			print("DLG dopo NON ORA: stato=", state, " quest=", quest_state(v.qid))
			interact(v)
			dlg["sel"] = 0
			dialog_confirm()
			print("DLG dopo ACCETTO: stato=", state, " quest=", quest_state(v.qid))
			interact(v)
			print("DLG riparla: ", dlg["text"], " opzioni=", dlg["opts"])
			dialog_close()
			qp()[v.qid]["p"] = 1
			print("DLG pronta: quest=", quest_state(v.qid))
			interact(v)
			var s0 := player.souls
			print("DLG consegna: ", dlg["text"], " opzioni=", dlg["opts"])
			dialog_confirm()
			print("DLG ricompensa: istanti +", player.souls - s0, " quest=", quest_state(v.qid), " stato=", state)
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--camptest"):
		tgs += 1
		if tgs == 3:
			state = "play"
			var by := {}
			for pr in props:
				if pr.kind == "bonfire":
					var tn: String = str(pr.spr.texture.resource_path.get_file())
					by[tn] = int(by.get(tn, 0)) + 1
			print("CAMP accampamenti nel mondo: ", by)
			player.max_hp = 500.0
			player.hp = 50.0
			day_t = 0.05
			var cp: Prop = null
			for pr in props:
				if pr.kind == "bonfire":
					cp = pr
					break
			player.position = cp.position + Vector2(0, 14)
			interact(cp)
			print("CAMP dormo: stato=", state, " ora prima=", day_clock())
		if tgs == 150:
			print("CAMP dopo il sonno: stato=", state, " ora=", day_clock(), " luce=", snappedf(day_light(), 0.01), " vita=", int(player.hp), "/", int(player.max_hp), " ripresa=", last_fire["area"], last_fire["cell"])
			# letto in una casa del villaggio
			var dst := ""
			for d in doors:
				var pr2: PackedStringArray = str(d["dest"]).split("|")
				if pr2[1] == "house" and in_settlement(Vector2i(int(pr2[2]), int(pr2[3]))):
					build_area(d["dest"])
					var beds: Array = props.filter(func(x): return x.kind == "bed_top")
					if beds.size() > 0:
						dst = d["dest"]
						break
			print("CAMP casa=", dst, " letti usabili=", props.filter(func(x): return x.kind == "bed_top").size())
			var bd: Prop = null
			for pr3 in props:
				if pr3.kind == "bed_top":
					bd = pr3
					break
			if bd != null:
				player.position = bd.position + Vector2(16, 6)
				state = "play"
				interact(bd)
				print("CAMP letto: ripresa=", last_fire["area"])
		if tgs == 300:
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--cachetest"):
		tgs += 1
		if tgs == 3:
			state = "play"
			var np := props.size()
			var nd0 := dest_cells.size()
			var ng := gen_chunks.size()
			print("CACHE mondo: props=", np, " blocchi=", ng, " MW=", Game.MW)
			var dst := ""
			for d in doors:
				if str(d["dest"]).begins_with("int|house"):
					dst = d["dest"]
					break
			var t0 := Time.get_ticks_msec()
			build_area(dst)
			print("CACHE dentro: area=", area, " MW=", Game.MW, " props=", props.size(), " (", Time.get_ticks_msec() - t0, " ms) cache=", not world_cache.is_empty())
			t0 = Time.get_ticks_msec()
			build_area("world")
			print("CACHE ritorno: area=", area, " MW=", Game.MW, " props=", props.size(), " blocchi=", gen_chunks.size(), " (", Time.get_ticks_msec() - t0, " ms) ents visibili=", ents.visible, " mondo pronto=", world_ready, " giocatore nel nodo=", player.get_parent() == ents)
			print("CACHE uguale: ", props.size() == np and gen_chunks.size() == ng, " dest_cells=", dest_cells.size(), " (prima ", nd0, ")")
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--streamtest"):
		tgs += 1
		var nowu := Time.get_ticks_usec()
		if tgs == 3:
			state = "play"
			player.max_hp = 99999.0
			player.hp = 99999.0
			print("STREAM inizio: blocchi=", gen_chunks.size(), " completi=", gen_chunks.values().count(true))
			stream_i = 0
			stream_path = road_paths.get(1, [])
			print("STREAM strada cemetery-palude: celle=", stream_path.size())
		if tgs > 3 and stream_path.size() > 0:
			# cammino lungo la strada a ~5 tile/s
			stream_i = mini(stream_path.size() - 1, stream_i + 1)
			var cc: Vector2i = stream_path[stream_i]
			player.position = cell_pos(cc)
			if tgs > 5:
				stream_max = maxi(stream_max, nowu - stream_last)
			stream_last = nowu
			if tgs % 120 == 0:
				print("STREAM f=", tgs, " cella=", cc, " blocchi=", gen_chunks.size(), " completi=", gen_chunks.values().count(true), " fps=", Engine.get_frames_per_second(), " frame max ms=", stream_max / 1000)
		if tgs == 900:
			print("STREAM fine: blocchi=", gen_chunks.size(), " completi=", gen_chunks.values().count(true), " nemici attivi=", enemies.size(), " critters=", critters.size())
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--poitest"):
		tgs += 1
		if tgs == 3:
			state = "play"
			var by := {}
			for po in pois:
				by[po["type"]] = int(by.get(po["type"], 0)) + 1
			print("POI totali=", pois.size(), " ", by)
			var seen_t := {}
			for po in pois:
				if seen_t.has(po["type"]):
					continue
				seen_t[po["type"]] = true
				var c: Vector2i = po["cell"]
				var p0 := block.size()
				var s0 := spawns.size()
				ensure_area(cell_pos(c), 2)
				var near_p := 0
				for pr in props:
					if Vector2(pr.cell).distance_to(Vector2(c)) < 16.0:
						near_p += 1
				var near_s := 0
				for sp in spawns:
					if (sp["pos"] as Vector2).distance_to(cell_pos(c)) < 16.0 * 16.0:
						near_s += 1
				print("POI ", po["type"], " ", c, " oggetti interattivi vicini=", near_p, " nemici fissi vicini=", near_s)
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--diffscale"):
		tgs += 1
		if tgs == 3:
			state = "play"
			for tier in [0, 2, 4]:
				var zm: float = 1.0 + tier * 0.28
				for lv in [1, 10, 20, 30]:
					player.lv = lv
					var e := Enemy.new()
					e.setup(self, "skeleton", zm, false, Color.WHITE)
					var c := Enemy.new()
					c.setup(self, "reaper", 1.0 + tier * 0.2, false, Color.WHITE)
					var b := Enemy.new()
					b.setup(self, "boss_wraith", 1.0, false, Color.WHITE)
					print("DIFF zona %d  lv%2d  scheletro hp=%3d dmg=%2d | campione hp=%3d dmg=%2d | boss hp=%4d dmg=%2d" % [tier, lv, int(e.hp), int(e.dmg), int(c.hp), int(c.dmg), int(b.hp), int(b.dmg)])
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--poidata"):
		tgs += 1
		if tgs == 3:
			PoiData.ensure_loaded()
			var bad := {}
			var all_ops: Array = []
			for t in PoiData.templates:
				all_ops.append_array(t["ops"])
			for t in PoiData.micro:
				all_ops.append_array(t["ops"])
			for op in all_ops:
				var names: Array = []
				match str(op[0]):
					"p", "pf", "t", "a", "ring":
						names = [str(op[1])]
					"r":
						names = op[1]
					"grid":
						names = [str(op[1]) + "0"]
				for nm in names:
					var nn := str(nm)
					if nn.begins_with("roof_") and nn.count("_") == 2:
						nn += "_0"
					var path := "res://assets/sprites/%s.png" % nn
					if not ResourceLoader.exists(path):
						bad[nn] = true
			print("POIDATA modelli=", PoiData.templates.size(), " micro=", PoiData.micro.size(), " sprite mancanti=", bad.keys())
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--tpltest"):
		tgs += 1
		if tgs == 3:
			state = "play"
			PoiData.ensure_loaded()
			var base: Vector2i = SEEDS[3] + Vector2i(-60, 70)
			ensure_area(cell_pos(base), 4)
			var rows := []
			var i := 0
			for t in PoiData.templates:
				var c := base + Vector2i((i % 6) * 36 - 90, (i / 6) * 36 - 60)
				ensure_area(cell_pos(c), 1)
				var p0 := block.size()
				var s0 := spawns.size()
				build_poi({"id": 500 + i, "type": t["type"], "tpl": t["id"], "cell": c, "n": t["name"]})
				rows.append("%s: celle occupate+%d nemici+%d" % [t["id"], block.size() - p0, spawns.size() - s0])
				i += 1
			print("TPL ", rows.size(), " modelli costruiti senza errori")
			print("TPL ", rows.slice(0, 12))
			print("TPL ", rows.slice(12, 24))
			print("TPL ", rows.slice(24, 36))
			print("TPL ", rows.slice(36))
			var mk := 0
			var micro_rows := []
			for mt in PoiData.micro:
				var mc := base + Vector2i((mk % 8) * 20 - 80, 150 + (mk / 8) * 20)
				ensure_area(cell_pos(mc), 1)
				var q0 := block.size()
				run_ops(mc, mt["ops"], false, true)
				micro_rows.append("%s+%d" % [mt["id"], block.size() - q0])
				mk += 1
			print("TPL micro ", micro_rows)
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--editstest"):
		tgs += 1
		if tgs == 3:
			var cs0: Vector2i = SEEDS[0]
			edit_buckets.clear()
			edits_loaded = true
			var lst: Array = []
			for ddx in range(-12, 13, 3):
				for ddy in range(-12, 13, 3):
					lst.append(["p", "zz_test", cs0.x + ddx, cs0.y + ddy])
			lst.append(["at", cs0.x + 2, cs0.y + 2, ["e", ["skeleton"], 3, 2]])
			var kk := Vector2i(cs0.x / CH, cs0.y / CH)
			for op in lst:
				var an := edit_anchor(op)
				var ck := Vector2i(an.x / CH, an.y / CH)
				if not edit_buckets.has(ck):
					edit_buckets[ck] = []
				edit_buckets[ck].append(op)
			for ck in edit_buckets.keys():
				run_ops(Vector2i.ZERO, edit_buckets[ck], false, false)
			var n := 0
			for pr in ents.get_children():
				if pr is Prop and pr.kind == "zz_test":
					n += 1
			print("EDITS seme=", new_seed(), " sprite nuovi piazzati=", n, " (su ", lst.size() - 1, ")")
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--remtest"):
		tgs += 1
		if tgs == 3:
			var left := 0
			var tot := 0
			for r in edits_data().get("remove", []):
				tot += 1
				for n in ents.get_children():
					if n is Prop and n.kind == str(r[0]) and n.cell == Vector2i(int(r[1]), int(r[2])):
						left += 1
			print("REMTEST richiesti=", tot, " ancora presenti=", left)
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--poptest"):
		tgs += 1
		if tgs == 3:
			var h1 := hash(spawns.map(func(x): return "%s%s" % [x["k"], x["pos"]]))
			var nb := block.size()
			var np := 0
			for n in ents.get_children():
				if n is Prop and n.scene:
					np += 1
			print("POPTEST seme=", world_seed, " sale=", pop_salt, " scenari(blocchi=", nb, ", oggetti=", np, ") nemici=", spawns.size(), " hash_nemici=", h1)
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--w3dbreaktest"):
		tgs += 1
		if tgs == 3:
			if not (skin is W3DSkin) or not (skin as W3DSkin).world_on:
				print("DEST3D FAIL: visuale 3D del mondo non attiva")
				get_tree().quit()
				return
			var skin3d := skin as W3DSkin
			var test_pos := Vector2.ZERO
			var test_chunk := Vector2i.ZERO
			var test_kind := ""
			var reg_count := 0
			var fence_count := 0
			var found := false
			for ck in skin3d.chunks:     # anche i barili dei blocchi cotti (nodi delle scene: non sono in "reg")
				for item in skin3d.chunks[ck].get("breakables", []):
					if not found and str(item["kind"]) in ["barrel", "crate", "hay"]:
						test_pos = item["pos"]
						test_chunk = ck
						test_kind = str(item["kind"])
						found = true
			for ck in ([] if found else skin3d.chunks):
				for entry in skin3d.chunks[ck].get("reg", []):
					reg_count += 1
					if str(entry[0]) in ["barrel", "crate", "hay"]:
						test_pos = entry[1]
						test_chunk = ck
						test_kind = str(entry[0])
						found = true
						break
				if found:
					break
				for item in skin3d.chunks[ck].get("breakables", []):
					fence_count += 1
					if str(item["kind"]) == "fence":
						test_pos = item["pos"]
						test_chunk = ck
						test_kind = "fence"
						found = true
						break
				if found:
					break
			if not found:
				for ck in skin3d.chunks:
					test_chunk = ck
					test_pos = Vector2(test_chunk) * W3D.CHS + Vector2(12, 12)
					found = true
					break
				if found:
					var test_hide_key := Vector2i(roundi(test_pos.x * 100.0), roundi(test_pos.y * 100.0))
					skin3d.ed_hide_keys.erase(test_hide_key)
					skin3d.ed_adds.append({"k": "barrel", "x": test_pos.x, "z": test_pos.y, "yaw": 0.0, "s": 12345, "sc": 1.0})
					skin3d._rebuild_world_chunk(test_chunk)
					skin3d._run_jobs(1e9)
					found = false
					for item in skin3d.chunks[test_chunk].get("breakables", []):
						if str(item["kind"]) == "barrel" and skin3d._world_prop_key(item["pos"]) == skin3d._world_prop_key(test_pos):
							test_kind = "barrel"
							found = true
							break
			if not found:
				print("DEST3D FAIL: nessun oggetto leggero nei blocchi caricati; registrati=", reg_count, " staccionate=", fence_count)
				get_tree().quit()
				return
			var key3d := skin3d._world_prop_key(test_pos)
			persist["broken"].erase(key3d)
			persist["w3d_hp"].erase(key3d)
			var test_dir := (test_pos - (player.position / Game.TS - skin3d.world_off)).normalized()
			if test_dir.is_zero_approx():
				test_dir = Vector2.RIGHT
			var test_origin := (test_pos - test_dir + skin3d.world_off) * Game.TS
			skin3d.hit_world_prop(test_origin, test_dir, 29.0, 1.0, 1.0, "bow", false)
			var survived_first: bool = not persist["broken"].has(key3d)
			skin3d.hit_world_prop(test_origin, test_dir, 29.0, 1.0, 1.0, "bow", false)
			skin3d._flush_rebuilds(0.0)
			skin3d._flush_rebuilds(0.0)
			skin3d._run_jobs(1e9)
			var still_visible := false
			if test_kind == "fence":
				for item in skin3d.chunks[test_chunk].get("breakables", []):
					if skin3d._world_prop_key(item["pos"]) == key3d:
						still_visible = true
						break
			else:
				for item in skin3d.chunks[test_chunk].get("breakables", []):
					if str(item["kind"]) == test_kind and skin3d._world_prop_key(item["pos"]) == key3d:
						still_visible = true
						break
			var roll_pos := test_pos + Vector2(3.0, 0.0)
			var roll_key := skin3d._world_prop_key(roll_pos)
			persist["broken"].erase(roll_key)
			persist["w3d_hp"].erase(roll_key)
			skin3d.ed_hide_keys.erase(Vector2i(roundi(roll_pos.x * 100.0), roundi(roll_pos.y * 100.0)))
			skin3d.ed_adds.append({"k": "crate", "x": roll_pos.x, "z": roll_pos.y, "yaw": 0.0, "s": 54321, "sc": 1.0})
			skin3d._rebuild_world_chunk(test_chunk)
			skin3d._run_jobs(1e9)
			var roll_dir := (roll_pos - (player.position / Game.TS - skin3d.world_off)).normalized()
			if roll_dir.is_zero_approx():
				roll_dir = Vector2.RIGHT
			var roll_origin := (roll_pos - roll_dir + skin3d.world_off) * Game.TS
			skin3d.hit_world_prop(roll_origin, roll_dir, 29.0, 1.0, 1.0, "sword", true)
			skin3d._flush_rebuilds(0.0)
			skin3d._flush_rebuilds(0.0)
			skin3d._run_jobs(1e9)
			var roll_visible := false
			for item in skin3d.chunks[test_chunk].get("breakables", []):
				if skin3d._world_prop_key(item["pos"]) == roll_key:
					roll_visible = true
					break
			print("DEST3D tipo=", test_kind, " primo colpo sopravvive=", survived_first, " secondo distrugge=", persist["broken"].has(key3d), " mesh rimossa=", not still_visible, " rotolata distrugge=", persist["broken"].has(roll_key), " mesh rimossa=", not roll_visible)
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--desttest"):
		tgs += 1
		if tgs == 3:
			state = "play"
			print("DEST oggetti=", dest_cells.size())
			var seen := {}
			for cc in dest_cells.keys():
				if not is_instance_valid(dest_cells[cc]):
					continue
				var pp: Prop = dest_cells[cc]
				var label := pp.dd
				if pp.dlight:
					label = "leggero " + pp.kind
				if seen.has(label):
					continue
				seen[label] = true
				var line := "DEST %s (%s, hp %d):" % [label, pp.dm, int(pp.hp_max)]
				for fam in Rpg.FAM:
					var mult := float(Rpg.FAM[fam]["lm"])
					var dmg := 10.0 * mult * Destruct.eff(fam, pp.dm)
					if pp.dlight:
						dmg = maxf(dmg, 8.0)
					var hits := int(ceil(pp.hp_max / dmg))
					line += " %s=%d" % [fam, hits]
				print(line)
			# prova reale: abbatti un albero e un muro di roccia
			var tc := Vector2i(-1, -1)
			for cc in dest_cells.keys():
				if is_instance_valid(dest_cells[cc]) and (dest_cells[cc] as Prop).dd == "albero":
					tc = cc
					break
			if tc.x >= 0:
				player.position = Vector2(tc) * Game.TS + Vector2(8 - 20, 8)
				var n := 0
				while dest_cells.has(tc) and n < 500:
					player.face = Vector2.RIGHT
					player.strike(29.0, 1.0, 1.0, 95.0, false)
					n += 1
				print("DEST albero abbattuto con spada in ", n, " colpi; broken=", persist["broken"].size(), " block=", block.has(tc))
			var rc := Vector2i(-1, -1)
			for y in range(20, Game.MH - 20):
				for x in range(20, Game.MW - 20):
					var cv := Vector2i(x, y)
					if terrain_breakable(cv) and biome[idx(cv)] in [0, 4, 5, 6] and is_floor(cv + Vector2i(-1, 0)):
						rc = cv
						break
				if rc.x >= 0:
					break
			if rc.x >= 0:
				player.position = Vector2(rc) * Game.TS + Vector2(8 - 20, 8)
				var n2 := 0
				while grid[idx(rc)] == 0 and n2 < 5000:
					world_strike(player.position, Vector2.RIGHT, 29.0, 1.0, 1.7, "hammer")
					n2 += 1
				print("DEST roccia bioma ", biome[idx(rc)], " col martello in ", n2, " colpi; grid=", grid[idx(rc)])
				grid[idx(rc)] = 0   # simula il ricaricamento del blocco: il taglio deve ripristinarsi
				apply_cuts(rc.x / CH, rc.y / CH)
				print("DEST persistenza taglio: grid dopo ricarica=", grid[idx(rc)])
			var tcv := Vector2i(-1, -1)
			for y in range(20, Game.MH - 20):
				for x in range(20, Game.MW - 20):
					var cv2 := Vector2i(x, y)
					if terrain_breakable(cv2) and biome[idx(cv2)] in [1, 2]:
						tcv = cv2
						break
				if tcv.x >= 0:
					break
			if tcv.x >= 0:
				var wp2 := Vector2(tcv) * Game.TS + Vector2(8, 8)
				var okp := false
				for dd in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
					if is_floor(tcv + dd) and not okp:
						okp = true
						player.position = wp2 + Vector2(dd) * 18.0
						var dirv := (wp2 - player.position).normalized()
						var n3 := 0
						while grid[idx(tcv)] == 0 and n3 < 500:
							world_strike(player.position, dirv, 29.0, 1.0, 1.0, "greatsword")
							n3 += 1
						print("DEST albero del bosco bioma ", biome[idx(tcv)], " col spadone in ", n3, " colpi; grid=", grid[idx(tcv)])
			print("DEST mats=", player.mats)
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--bonustest"):
		tgs += 1
		if tgs == 3:
			state = "play"
			for t in ["farm", "church", "altar", "bandits", "tower", "cave", "well", "hamlet", "boh"]:
				poi_bonus(t, player.position)
				print("BONUS ", t, " souls=", player.souls)
			print("BONUS borsa=", player.items, " souls=", player.souls)
			var chests := 0
			var tagged := 0
			for po in pois:
				if po.get("built", false):
					pass
			for pr in props:
				if pr.kind == "chest":
					chests += 1
					if pr.has_meta("poi") and str(pr.get_meta("poi")) != "":
						tagged += 1
			print("BONUS scrigni=", chests, " di luogo=", tagged)
			var n := 0
			for pr in props:
				if pr.kind == "page" and n < 3:
					n += 1
					player.position = pr.position
			print("BONUS hint=", page_hint())
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--crafttest"):
		tgs += 1
		if tgs == 3:
			state = "play"
			player.max_hp = 200.0
			player.hp = 60.0
			var nres := 0
			var kinds := {}
			for pr in props:
				if str(pr.kind).begins_with("res_"):
					nres += 1
					kinds[pr.kind] = int(kinds.get(pr.kind, 0)) + 1
			print("CRAFT nodi di raccolta nel mondo iniziale=", nres, " ", kinds)
			var node: Prop = null
			for pr in props:
				if str(pr.kind).begins_with("res_"):
					node = pr
					break
			player.position = node.position + Vector2(0, 8)
			var k0 := str(node.kind)
			interact(node)
			print("CRAFT raccolto ", k0, ": ", player.mats)
			for e in 12:
				mat_drops("deer", false)
				mat_drops("skeleton", false)
				mat_drops("wolf", true)
			for k in ["erba", "fungo", "legna", "minerale", "pelle", "carne", "osso"]:
				player.mats[k] = int(player.mats.get(k, 0)) + 14
			print("CRAFT materiali: ", player.mats)
			player.flasks = 1
			var w0: float = float(player.weapon()["b"])
			var d0 := player.dmg()
			for i in RECIPES.size():
				var before := int(player.mats.get("osso", 0))
				craft_do(i)
			print("CRAFT borsa dopo la creazione: ", player.items, " fiale=", player.flasks, " buffs=", player.buffs.keys())
			player.hp = 10.0
			var cyc: Array = []
			for k in 12:
				cyc.append(item_current())
				item_cycle()
			print("CRAFT ciclo oggetti: ", cyc)
			for k in 30:
				item_use()
				if item_ids().is_empty():
					break
			print("CRAFT borsa dopo l'uso: ", player.items)
			print("CRAFT dopo tutte le ricette: fiale=", player.flasks, " vita=", int(player.hp), " buffs=", player.buffs.keys(), " arma +", snappedf(float(player.weapon()["b"]) - w0, 0.01), " affilature=", player.weapon().get("u", 0), " reliquie=", player.relics)
			print("CRAFT danno: ", snappedf(d0, 0.1), " -> ", snappedf(player.dmg(), 0.1), " (con tonico di forza e affilatura)")
			# l'affilatura ha un tetto
			for i in 8:
				player.mats["minerale"] = 20
				player.mats["legna"] = 20
				craft_do(5)
			print("CRAFT affilatura massima: ", player.weapon().get("u", 0), " (tetto 5)")
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--keytest"):
		tgs += 1
		if tgs == 5:
			print("KEY prima: archivio=", door_lock_msg("int|archive|1|1"), " | sanatorio=", door_lock_msg("int|sanatorium|1|1"))
			var nk := 0
			var nl := 0
			for pr in props:
				if pr.kind == "key":
					nk += 1
					interact(pr)
					break
			for pr in props:
				if pr.kind == "lever":
					nl += 1
					interact(pr)
					break
			print("KEY trovati chiave=", nk, " leva=", nl)
			print("KEY dopo: archivio=[", door_lock_msg("int|archive|1|1"), "] sanatorio=[", door_lock_msg("int|sanatorium|1|1"), "]")
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--journeytest"):
		tgs += 1
		if tgs == 5:
			persist["journey"] = 0
			persist["bosses"]["boss_jailer"] = true
			run_mode = true      # l apparecchio in mano
			for k in JOURNEY_N + 1:
				print("JOURNEY tappa ", journey_step(), " | ", objective(), " | souls=", player.souls)
				match journey_step():
					0:
						player.position = journey_target()
					1:
						pages_found = 1
					2:
						Story.flags(self)[Story.BARN_ASSAULT] = "done"
					3:
						player.lv = 3
					4:
						player.position = journey_target()
				journey_update()
			print("JOURNEY fine: ", objective())
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--barnassaulttest"):
		tgs += 1
		if tgs == 5:
			persist["bosses"]["boss_jailer"] = true
			persist["journey"] = Missions.BARN_STAGE
			persist["journey_v"] = Missions.VERSION
			var story_flags := Story.flags(self)
			story_flags[Story.INV] = true
			story_flags.erase(Story.BARN_ASSAULT)
			Story.barn_runner = null
			Story.barn_runtime = false
			Story.barn_t = 0.0
			Story.barn_horde_kills = 0
			Story.barn_horde_spawns = 0
			Story.barn_wait = 0.0
			Story.update(self, 0.05)
			print("BARN prima del ritardo: stato=", Story.barn_status(self))
			Story.barn_wait = Story.BARN_DELAY       # il contadino arriva solo dopo il ritardo: lo salto
			player.items.erase("arrosto")
			player.focus = Player.MAX_FOCUS
			settings["auto_fire"] = true
			state = "play"
			Story.update(self, 0.05)
			var steps := 0
			while steps < 400 and Story.barn_status(self) != "march":
				Story.update(self, 0.05)
				steps += 1
			var asked := Story.barn_status(self) == "march" and player.zmode == 0 and state == "dialog"
			state = "play"
			if barn_pos.x >= 0.0:
				player.position = barn_pos * 16.0 + Vector2(0, 5 * 16)
			Story.update(self, 0.05)      # arrivando al fienile l'assalto comincia (questo passo non consuma tempo)
			var started := asked and Story.barn_status(self) == "active" and player.zmode == 1
			var automatic_fire_disabled := not bool(settings["auto_fire"])
			var camera_height_reasonable := skin is W3DSkin and is_equal_approx((skin as W3DSkin).cam_extra, Story.BARN_CAM) and Story.BARN_CAM <= 10.0
			state = "play"
			clear_horde()
			horde_t = 0.0
			horde_update(1.0)
			var horde_count := 0
			var horde_within_view := true
			var horde_early_weak := true
			for enemy in enemies:
				if enemy.horde:
					horde_count += 1
					if enemy.position.distance_to(player.position) > 220.0:
						horde_within_view = false
					if not ["rat", "goblin", "kobold", "skeleton", "crow"].has(enemy.kind):
						horde_early_weak = false
			var saved_barn_t := Story.barn_t
			var saved_barn_spawns := Story.barn_horde_spawns
			Story.barn_horde_spawns = 0
			Story.barn_t = Story.BARN_TIME
			var early_mages := 0
			var early_roster_weak := true
			for i in 20:
				var kind := Story.barn_horde_enemy_kind()
				if kind == "goblin_shaman":
					early_mages += 1
				elif not Story.BARN_WEAK_ENEMIES.has(kind):
					early_roster_weak = false
			Story.barn_t = 30.0
			Story.barn_horde_spawns = 4
			var middle_kind := Story.barn_horde_enemy_kind()
			Story.barn_t = 19.0
			Story.barn_horde_spawns = 4
			var late_kind := Story.barn_horde_enemy_kind()
			var staged_difficulty := middle_kind == "ghoul" and ["orc", "troll"].has(late_kind)
			Story.barn_t = saved_barn_t
			Story.barn_horde_spawns = saved_barn_spawns
			var souls: Array[int] = []
			for i in 5:
				souls.append(Story.barn_horde_soul_reward(40))
			var reduced_souls := souls.count(0) == 4 and souls[4] == 10
			var countdown_active := true
			Story.update(self, Story.BARN_TIME - 0.05)
			countdown_active = Story.barn_status(self) == "active" and Story.barn_t > 0.0 and Story.barn_t <= 0.051
			Story.update(self, 0.04)
			countdown_active = countdown_active and Story.barn_status(self) == "active" and Story.barn_t > 0.0
			Story.update(self, 0.02)
			Story.update(self, 0.05)
			var completed := Story.barn_done(self) and player.zmode == 0
			var automatic_fire_restored := bool(settings["auto_fire"])
			journey_update()
			var advanced := journey_step() == Missions.BARN_STAGE + 1 and int(player.items.get("arrosto", 0)) == 2
			var limited_waves := horde_count > 0 and horde_count <= 3
			var few_casters := early_mages == 1
			print("BARN richiesta=", started, " auto_fire_off=", automatic_fire_disabled, " nemici_onda=", horde_count, " visibili=", horde_within_view, " deboli_iniziali=", horde_early_weak and early_roster_weak, " incantatori_su_20=", early_mages, " difficolta_progressiva=", staged_difficulty, " anime_ridotte=", reduced_souls, " camera=", camera_height_reasonable, " conto_alla_rovescia=", countdown_active, " conclusa=", completed, " auto_fire_ripristinato=", automatic_fire_restored, " progresso=", advanced, " avvicinamento=", steps, " obiettivo=", objective())
			assert(started and automatic_fire_disabled and limited_waves and horde_within_view and horde_early_weak and early_roster_weak and few_casters and staged_difficulty and reduced_souls and camera_height_reasonable and countdown_active and completed and automatic_fire_restored and advanced, "Assalto al fienile non completato correttamente")
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--ufomovie"):
		_ufo_movie_test()
	if OS.get_cmdline_user_args().has("--ufoedittest"):
		_ufo_edit_test()
	if OS.get_cmdline_user_args().has("--invasiontest"):
		_invasion_test()
	if OS.get_cmdline_user_args().has("--ufofps"):
		_ufo_fps_test()
	if OS.get_cmdline_user_args().has("--anni80shot"):
		_anni80_test()
	if OS.get_cmdline_user_args().has("--temporalclearingtest"):
		tgs += 1
		if tgs == 5:
			if area != "world":
				_do_change("world")
			_debug_build_list()
			var direct_mode_index := -1
			for i in debug_list.size():
				if str(debug_list[i][0]) == "debug_mode:temporal_clearing":
					direct_mode_index = i
					break
			var registered := direct_mode_index >= 0 and mission_test_entries.filter(func(entry): return entry["kind"] == "mode" and entry["id"] == "temporal_clearing").size() == 1
			DebugMenu.focus(self, "debug_mode:temporal_clearing")
			debug_return_state = "play"
			state = "debug"
			var accept_mode := InputEventAction.new()
			accept_mode.action = "ui_accept"
			accept_mode.pressed = true
			_unhandled_input(accept_mode)
			side_scroll_spawn_t = 100.0
			side_scroll_laser_cd = 100.0
			_side_scroll_spawn_drop("tostapane")
			var drop_created := side_scroll_drops.size() == 1
			var bubble_materialized := false
			var bubble_closed := false
			var ground_explosion_delayed := false
			var nonexplosive_remains := false
			var laser_charge_ok := false
			var laser_duration_ok := false
			var laser_tracking_ok := false
			var laser_damage_ok := false
			var laser_end_ok := false
			var ground_fuse := 0.0
			var varied_roster := TEMPORAL_DROP_KINDS.size() >= 24 and TEMPORAL_DROP_KINDS.all(func(kind): return W3DChrono.has(str(kind)))
			var logical_explosives := TEMPORAL_EXPLOSIVE_KINDS.has("tostapane") and TEMPORAL_EXPLOSIVE_KINDS.has("mina") and not TEMPORAL_EXPLOSIVE_KINDS.has("racchetta") and not TEMPORAL_EXPLOSIVE_KINDS.has("stivali")
			var fisheye_active := is_equal_approx(float((skin as W3DSkin).post_mat.get_shader_parameter("fisheye")), W3DSkin.TEMPORAL_FISHEYE)
			if drop_created:
				var impact_target: Vector2 = side_scroll_drops[0]["target"]
				var drop_visual: Node3D = side_scroll_drops[0]["node"]
				var drop_shadow: Node3D = side_scroll_drops[0]["shadow"]
				var drop_bubble: Node3D = side_scroll_drops[0]["bubble"]
				var spawned_at_ufo := Vector2(drop_visual.position.x, drop_visual.position.z).distance_to(Vector2(side_scroll_ufo.position.x, side_scroll_ufo.position.z)) < 0.1
				var shadow_created := is_instance_valid(drop_shadow)
				var shadow_is_round_large_translucent := false
				if shadow_created and drop_shadow.get_child_count() >= 2:
					var test_fill := drop_shadow.get_child(0) as MeshInstance3D
					var test_ring := drop_shadow.get_child(1) as MeshInstance3D
					var test_fill_mesh := test_fill.mesh as CylinderMesh
					var test_ring_mesh := test_ring.mesh as TorusMesh
					var test_fill_material := test_fill.material_override as StandardMaterial3D
					var test_ring_material := test_ring.material_override as StandardMaterial3D
					shadow_is_round_large_translucent = test_fill_mesh.radial_segments >= 48 and is_equal_approx(test_fill_mesh.top_radius, 1.6) and test_ring_mesh.rings >= 24 and test_ring_mesh.ring_segments >= 48 and is_equal_approx(test_ring_mesh.outer_radius, 2.25) and test_fill_material.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and test_ring_material.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA
				(skin as W3DSkin).side_scroll_temporal_update_shadow(drop_shadow, impact_target, 0.5, 0.0)
				if shadow_is_round_large_translucent:
					var updated_test_ring_material := (drop_shadow.get_child(1) as MeshInstance3D).material_override as StandardMaterial3D
					shadow_is_round_large_translucent = updated_test_ring_material.albedo_color.a <= 0.08
				temporal_clearing_test_results["shadow_is_round_large_translucent"] = shadow_is_round_large_translucent
				_side_scroll_update_temporal(0.25)
				bubble_materialized = is_instance_valid(drop_bubble) and drop_bubble.visible and drop_bubble.get_child_count() >= 20 and drop_visual.scale.length() > 0.1
				if OS.get_cmdline_user_args().has("--temporalbubbleshot"):
					return
				_side_scroll_update_temporal(TEMPORAL_MATERIALIZE_DURATION)
				bubble_closed = is_instance_valid(drop_bubble) and not drop_bubble.visible
				_side_scroll_update_temporal(float(side_scroll_drops[0]["flight_time"]) + 0.02)
				ground_fuse = float(side_scroll_drops[0]["fuse"])
				ground_explosion_delayed = side_scroll_drops.size() == 1 and bool(side_scroll_drops[0]["landed"]) and float(side_scroll_drops[0]["age"]) < ground_fuse
				temporal_clearing_test_results["spawned_at_ufo"] = spawned_at_ufo
				temporal_clearing_test_results["drop_below_ufo"] = is_equal_approx(side_scroll_ufo.position.y - float(side_scroll_drops[0]["start_world_y"]), TEMPORAL_DROP_BELOW_UFO)
				temporal_clearing_test_results["landing_shadow"] = shadow_created
			var landed := drop_created and bool(side_scroll_drops[0]["landed"])
			var passes_through := false
			var moves_in_depth := false
			var skin3d := skin as W3DSkin
			var saved_position := player.position
			for depth_step in [Vector2(0, -16), Vector2(0, 16)]:
				var depth_target: Vector2 = player.position + depth_step
				if depth_target.y < side_scroll_start_y + player.radius or depth_target.y > side_scroll_goal_y - player.radius or not skin3d.world_free(depth_target, player.radius):
					continue
				move_body(player, depth_step, player.radius)
				moves_in_depth = absf(player.position.y - saved_position.y) > 0.1
				player.position = saved_position
				if moves_in_depth:
					break
			if landed:
				var obstacle_position: Vector2 = side_scroll_drops[0]["target"] * Game.TS
				var combined_radius := player.radius + float(side_scroll_drops[0]["radius"])
				var approach_direction := Vector2.ZERO
				var found_approach := false
				for direction in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
					var candidate: Vector2 = obstacle_position + direction * (combined_radius + 18.0)
					if candidate.x < side_scroll_start_x + player.radius or candidate.x > side_scroll_goal_x - player.radius or candidate.y < side_scroll_start_y + player.radius or candidate.y > side_scroll_goal_y - player.radius:
						continue
					if skin3d.world_free(candidate, player.radius):
						approach_direction = direction
						player.position = candidate
						found_approach = true
						break
				if found_approach:
					# l'oggetto a terra non deve cambiare nulla: lo stesso passo arriva nello stesso punto con e senza
					var approach_start := player.position
					var walk := -approach_direction * (combined_radius + 40.0)
					move_body(player, walk, player.radius)
					var with_drop := player.position
					player.position = approach_start
					var fallen := side_scroll_drops.duplicate()
					side_scroll_drops.clear()
					move_body(player, walk, player.radius)
					side_scroll_drops.append_array(fallen)
					passes_through = player.position.distance_to(with_drop) < 0.01 and with_drop.distance_to(approach_start) > 8.0
			player.position = saved_position
			if landed:
				_side_scroll_update_temporal(ground_fuse + 0.02)
				ground_explosion_delayed = ground_explosion_delayed and side_scroll_drops.is_empty()
				var ground_explosion_visible := false
				for child in (skin as W3DSkin).vp.get_children():
					if child is CPUParticles3D and str(child.name).begins_with("TemporalUfoImpact_"):
						ground_explosion_visible = true
						break
				ground_explosion_delayed = ground_explosion_delayed and ground_explosion_visible
			var explosions_before_racket := 0
			for child in (skin as W3DSkin).vp.get_children():
				if child is CPUParticles3D and str(child.name).begins_with("TemporalUfoImpact_"):
					explosions_before_racket += 1
			_side_scroll_spawn_drop("racchetta")
			if side_scroll_drops.size() == 1:
				var racket_flight_time := float(side_scroll_drops[0]["flight_time"])
				_side_scroll_update_temporal(TEMPORAL_MATERIALIZE_DURATION + racket_flight_time + 0.1)
				_side_scroll_update_temporal(1.5)
				var explosions_after_racket := 0
				for child in (skin as W3DSkin).vp.get_children():
					if child is CPUParticles3D and str(child.name).begins_with("TemporalUfoImpact_"):
						explosions_after_racket += 1
				nonexplosive_remains = side_scroll_drops.size() == 1 and str(side_scroll_drops[0]["kind"]) == "racchetta" and bool(side_scroll_drops[0]["landed"]) and float(side_scroll_drops[0]["age"]) > 1.3 and not (side_scroll_drops[0]["shadow"] as Node3D).visible and explosions_after_racket == explosions_before_racket
				_side_scroll_remove_drop(0)
			side_scroll_laser_cd = 0.0
			_side_scroll_update_temporal(0.02)
			var laser_node := (skin as W3DSkin).side_scroll_temporal_laser_root
			laser_charge_ok = side_scroll_laser_charge > 0.0 and side_scroll_laser_t <= 0.0 and is_instance_valid(laser_node) and laser_node.visible
			player.position += Vector2(48.0, 0.0)
			_side_scroll_update_temporal(TEMPORAL_LASER_CHARGE_DURATION + 0.02)
			laser_duration_ok = side_scroll_laser_charge <= 0.0 and side_scroll_laser_t >= 2.0 and side_scroll_laser_t <= TEMPORAL_LASER_DURATION and is_instance_valid(laser_node) and laser_node.visible
			if OS.get_cmdline_user_args().has("--temporallasershot"):
				return
			var laser_target_before := side_scroll_laser_target
			player.position += Vector2(64.0, 0.0)
			_side_scroll_update_temporal(0.4)
			var laser_travel := side_scroll_laser_target.distance_to(laser_target_before)
			laser_tracking_ok = laser_travel > 0.1 and laser_travel <= TEMPORAL_LASER_TRACK_SPEED * 0.4 + 0.05
			player.position = side_scroll_laser_target * Game.TS
			player.inv = 0.0
			var hp_before_laser := player.hp
			_side_scroll_update_temporal(0.05)
			laser_damage_ok = player.hp < hp_before_laser
			_side_scroll_update_temporal(TEMPORAL_LASER_DURATION)
			laser_end_ok = side_scroll_laser_t <= 0.0 and side_scroll_laser_charge <= 0.0 and side_scroll_laser_cd > 0.0 and is_instance_valid(laser_node) and not laser_node.visible
			player.position = saved_position
			player.hp = player.max_hp
			player.inv = 0.0
			var wave_start_count := side_scroll_drops.size()
			var wave_count := _side_scroll_spawn_wave()
			var wave_spawned := wave_count >= 2 and wave_count <= 4 and side_scroll_drops.size() - wave_start_count == wave_count
			side_scroll_weapon_family = "rocket"
			side_scroll_weapon_t = 5.0
			_side_scroll_fire_temporal_weapon()
			var shot_fired := side_scroll_temporal_shots.size() == 1
			var weapon_consumed_after_shot := shot_fired and side_scroll_weapon_t <= 0.0 and side_scroll_weapon_family.is_empty()
			_side_scroll_fire_temporal_weapon()
			var only_one_projectile := side_scroll_temporal_shots.size() == 1
			var shot_node: Node3D = side_scroll_temporal_shots[0]["node"] if shot_fired else null
			var shot_aims_at_ufo := shot_fired and Vector3(side_scroll_temporal_shots[0]["target"]).distance_to(side_scroll_ufo.position) < 0.01
			var weapon_projectile_is_3d := shot_fired and shot_node.get_child_count() >= 4
			var shot_duration := float(side_scroll_temporal_shots[0]["duration"]) + 0.01 if shot_fired else 0.0
			_side_scroll_update_temporal(shot_duration)
			var shot_hit_ufo := side_scroll_ufo_hits == 1
			var impact_explosion_visible := false
			for child in (skin as W3DSkin).vp.get_children():
				if child is CPUParticles3D and str(child.name).begins_with("TemporalUfoImpact_"):
					impact_explosion_visible = true
					break
			for _hit in range(6 - side_scroll_ufo_hits):
				_side_scroll_register_ufo_hit()
			var ufo_stays_after_six_hits := side_scroll_ufo_hits == 6 and side_scroll_ufo_escape_t <= 0.0
			_side_scroll_register_ufo_hit()
			var ufo_stays_after_seven_hits := side_scroll_ufo_hits == 7 and side_scroll_ufo_escape_t <= 0.0
			_side_scroll_register_ufo_hit()
			var ufo_escaped := side_scroll_ufo_hits == TEMPORAL_UFO_HITS_TO_ESCAPE and side_scroll_ufo_escape_t > 0.0 and is_instance_valid(side_scroll_ufo)
			var ufo_not_destroyed := is_instance_valid(side_scroll_ufo) and side_scroll_ufo.is_inside_tree()
			(skin as W3DSkin).side_scroll_temporal_update(side_scroll_ufo_t + 0.2, true, 0.2)
			var escape_smoke_visible := false
			for child in (skin as W3DSkin).side_scroll_temporal_root.get_children():
				if child.name == "TemporalEscapeSmoke" and child is CPUParticles3D and (child as CPUParticles3D).one_shot:
					escape_smoke_visible = true
					break
			var ufo_is_original := side_scroll_ufo is MeshInstance3D and (side_scroll_ufo as MeshInstance3D).mesh == W3DCine.ufo_mesh()
			var clearing_anchor := temporal_clearing_restart_position
			var death_reset := _side_scroll_reset_temporal_clearing_after_death()
			var death_reset_ok := death_reset and temporal_clearing_restart_pending and not side_scroll_active
			player.position = clearing_anchor + Vector2(TEMPORAL_CLEARING_RESTART_RADIUS + 1.0, 0.0)
			var restart_waits_for_attack_point := not _try_restart_temporal_clearing() and not side_scroll_active
			player.position = clearing_anchor
			var restarted_at_attack_point := _try_restart_temporal_clearing() and side_scroll_active and side_scroll_mode == "temporal_clearing" and side_scroll_ufo_hits == 0
			var wave_interval_0 := _side_scroll_temporal_wave_interval_bounds(0)
			var wave_interval_2 := _side_scroll_temporal_wave_interval_bounds(2)
			var wave_interval_4 := _side_scroll_temporal_wave_interval_bounds(4)
			var wave_interval_6 := _side_scroll_temporal_wave_interval_bounds(6)
			var materialization_frequency_escalates := wave_interval_0.x > wave_interval_2.x and wave_interval_2.x > wave_interval_4.x and wave_interval_4.x > wave_interval_6.x and wave_interval_0.y > wave_interval_2.y and wave_interval_2.y > wave_interval_4.y and wave_interval_4.y > wave_interval_6.y
			temporal_clearing_test_results = {
				"registered": registered,
				"mode_started": side_scroll_active and side_scroll_mode == "temporal_clearing",
				"visuals_created": is_instance_valid(side_scroll_ufo) and side_scroll_bubble == null and ufo_is_original,
				"no_bubble": side_scroll_bubble == null,
				"drop_landed": landed,
				"drops_never_block": passes_through,
				"drop_spawned_at_ufo": bool(temporal_clearing_test_results.get("spawned_at_ufo", false)),
				"drop_below_ufo": bool(temporal_clearing_test_results.get("drop_below_ufo", false)),
				"landing_shadow": bool(temporal_clearing_test_results.get("landing_shadow", false)),
				"shadow_is_round_large_translucent": bool(temporal_clearing_test_results.get("shadow_is_round_large_translucent", false)),
				"bubble_materialized": bubble_materialized,
				"bubble_closed": bubble_closed,
				"ground_explosion_delayed": ground_explosion_delayed,
				"nonexplosive_remains": nonexplosive_remains,
				"laser_charge": laser_charge_ok,
				"laser_duration": laser_duration_ok,
				"laser_tracking": laser_tracking_ok,
				"laser_damage": laser_damage_ok,
				"laser_end": laser_end_ok,
				"varied_roster": varied_roster,
				"logical_explosives": logical_explosives,
				"fisheye_active": fisheye_active,
				"moves_in_depth": moves_in_depth,
				"wave_has_two_to_four_drops": wave_spawned,
				"weapon_shot_hits_ufo": shot_fired and shot_hit_ufo and weapon_projectile_is_3d and only_one_projectile and shot_aims_at_ufo,
				"weapon_consumed_after_shot": weapon_consumed_after_shot,
				"impact_explosion_visible": impact_explosion_visible,
				"ufo_escapes_without_destruction": ufo_escaped and ufo_not_destroyed and escape_smoke_visible,
				"ufo_waits_until_eight_hits": ufo_stays_after_six_hits and ufo_stays_after_seven_hits and ufo_escaped,
				"materialization_frequency_escalates": materialization_frequency_escalates,
				"death_resets_clearing": death_reset_ok,
				"restart_waits_for_attack_point": restart_waits_for_attack_point,
				"restart_at_attack_point": restarted_at_attack_point,
			}
		if tgs == 6:
			if OS.get_cmdline_user_args().has("--temporallasershot"):
				var laser_shot_result := get_viewport().get_texture().get_image().save_png("user://temporal_laser_test.png")
				print("TEMPORAL LASER screenshot=", laser_shot_result)
				get_tree().quit()
				return
			if OS.get_cmdline_user_args().has("--temporalbubbleshot"):
				var bubble_shot_result := get_viewport().get_texture().get_image().save_png("user://temporal_bubble_test.png")
				print("TEMPORAL BUBBLE screenshot=", bubble_shot_result)
				get_tree().quit()
				return
			if OS.get_cmdline_user_args().has("--temporalshot"):
				var shot_result := get_viewport().get_texture().get_image().save_png("user://temporal_clearing_test.png")
				print("TEMPORAL CLEARING screenshot=", shot_result)
			var temporal_camera: Camera3D = (skin as W3DSkin).cam
			var camera_focus := side_scroll_temporal_center.lerp(player.position / Game.TS, 0.5)
			var camera_tracks_subject := Vector2(temporal_camera.position.x, temporal_camera.position.z).distance_to(Vector2(camera_focus.x, camera_focus.y + 24.0)) < 2.0
			var camera_framed := temporal_camera.projection == Camera3D.PROJECTION_PERSPECTIVE and is_equal_approx(temporal_camera.fov, 38.6) and camera_tracks_subject and absf(absf(temporal_camera.rotation_degrees.x) - 34.5) < 8.0
			var clearing_is_wide := side_scroll_goal_x - side_scroll_start_x >= 30.0 * Game.TS and side_scroll_goal_y - side_scroll_start_y >= 30.0 * Game.TS
			temporal_clearing_test_results["camera_framed"] = camera_framed
			temporal_clearing_test_results["clearing_is_wide"] = clearing_is_wide
			_mission_test_restore()
			var cleaned := not mission_test_active and not side_scroll_active and side_scroll_drops.is_empty() and side_scroll_ufo == null and side_scroll_bubble == null and side_scroll_laser_t <= 0.0 and side_scroll_laser_charge <= 0.0 and not is_instance_valid((skin as W3DSkin).side_scroll_temporal_laser_root)
			temporal_clearing_test_results["cleanup"] = cleaned
			temporal_clearing_test_results["fisheye_restored"] = is_zero_approx(float((skin as W3DSkin).post_mat.get_shader_parameter("fisheye")))
			print("TEMPORAL LASER charge=", temporal_clearing_test_results.get("laser_charge", false), " duration=", temporal_clearing_test_results.get("laser_duration", false), " tracking=", temporal_clearing_test_results.get("laser_tracking", false), " damage=", temporal_clearing_test_results.get("laser_damage", false), " end=", temporal_clearing_test_results.get("laser_end", false))
			print("TEMPORAL CLEARING new effects bubble=", temporal_clearing_test_results.get("bubble_materialized", false), " bubble_closed=", temporal_clearing_test_results.get("bubble_closed", false), " delayed_explosion=", temporal_clearing_test_results.get("ground_explosion_delayed", false), " racket_no_explosion=", temporal_clearing_test_results.get("nonexplosive_remains", false), " varied_roster=", temporal_clearing_test_results.get("varied_roster", false), " fisheye=", temporal_clearing_test_results.get("fisheye_active", false), " fisheye_restored=", temporal_clearing_test_results.get("fisheye_restored", false))
			print("TEMPORAL CLEARING effects no_bubble=", temporal_clearing_test_results.get("no_bubble", false), " one_shot_per_weapon=", temporal_clearing_test_results.get("weapon_consumed_after_shot", false), " impact_explosion=", temporal_clearing_test_results.get("impact_explosion_visible", false), " escape_smoke=", temporal_clearing_test_results.get("ufo_escapes_without_destruction", false), " camera_fov=", temporal_camera.fov)
			print("TEMPORAL CLEARING test menu=", temporal_clearing_test_results.get("registered", false), " modalita=", temporal_clearing_test_results.get("mode_started", false), " radura_ampia=", clearing_is_wide, " camera_3_4=", camera_framed, " cleanup=", cleaned)
			assert(temporal_clearing_test_results.values().all(func(value): return bool(value)), "Test Radura Temporale non valido: %s" % str(temporal_clearing_test_results))
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--storytest"):
		tgs += 1
		if tgs == 5:
			persist["bosses"]["boss_jailer"] = true
			var fire: Prop = null
			for pr in props:
				if pr.kind == "bonfire" and Story.blocks_fire(self, pr):
					fire = pr
			Story.on_prison_exit(self)
			Story.update(self, 0.1)
			var rd0: float = (Story.runner as Prop).position.distance_to(player.position) if is_instance_valid(Story.runner) else -1.0
			print("STORY corridore creato a ", snappedf(rd0 / 16.0, 0.1), " celle; frecce: ", obj_targets().map(func(t): return str(t["n"]) + "@" + str(snapped(t["p"].distance_to(player.position) / 16.0, 0.1))))
			var steps := 0
			while steps < 400 and not Story.is_done(self, Story.ESCAPE_INTRO):
				Story.update(self, 0.05)
				steps += 1
			print("STORY dialogo corridore: stato=", state, " testo=", str(dlg.get("text", "")).substr(0, 40), " dopo ", steps, " passi")
			state = "play"
			print("STORY area=", area, " libero=", Story.village_free(self), " nemici evento=", Story.total, " falo bloccato trovato=", fire != null, " acceso=", fire != null and fire.lit)
			Story.update(self, 0.6)
			print("STORY obiettivo: ", objective(), " | msg=", msg)
			rest(fire)
			print("STORY riposo bloccato, msg=", msg)
			var first := true
			for e in spawns.duplicate():
				if e.get("story", "") == "invasione":
					Story.on_kill(self, e)
					e["alive"] = false
					if first:
						first = false
						spawn_all()     # riposo: i morti non devono tornare
						Story.world_setup(self)
						print("STORY dopo 1 morto e riposo: restano=", Story.left_n, " spawn evento=", spawns.filter(func(x): return x.get("story", "") == "invasione").size())
			Story.update(self, 0.6)
			print("STORY dopo strage: libero=", Story.village_free(self), " falo acceso=", fire.lit, " obiettivo: ", objective())
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--eventtest"):
		tgs += 1
		if tgs == 5:
			var pc0 := Vector2i(floori(player.position.x / Game.TS), floori(player.position.y / Game.TS))
			var n0 := enemies.size()
			event_ambush(pc0 + Vector2i(40, 0))
			print("EVENT imboscata: nemici +", enemies.size() - n0)
			var n1 := enemies.size()
			event_treasure(pc0)
			print("EVENT tesoro: cassa=", ev_chest != null, " guardiani +", enemies.size() - n1, " msg=", msg)
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--secrettest"):
		tgs += 1
		if tgs == 5:
			var nd := 0
			for pr in props:
				if pr.kind == "dig":
					nd += 1
			print("SECRET tumuli nel mondo caricato=", nd)
			var made := 0
			for pr in props.duplicate():
				if pr.kind == "dig" and made < 20:
					player.position = pr.position
					var s0 := player.souls
					dig_up(pr)
					made += 1
			print("SECRET scavati=", made, " istanti ora=", player.souls, " messaggio=", msg)
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--landtest"):
		tgs += 1
		if tgs == 5:
			var cnt := {}
			for sdc in SEEDS:
				ensure_area(cell_pos(sdc), 3)
			for pr in ents.get_children():
				if not (pr is Prop):
					continue
				for pf in ["ruin_tower", "circle_top", "pond_top", "pond_swa", "arch_top", "stump_big", "bone_pit"]:
					if str(pr.kind).begins_with(pf):
						cnt[pf] = int(cnt.get(pf, 0)) + 1
			print("LAND strutture nuove nel mondo caricato: ", cnt, " (props totali ", props.size(), ")")
			var pc1 := Vector2i(floori(player.position.x / Game.TS), floori(player.position.y / Game.TS)) + Vector2i(0, 12)
			for nm1 in ["ruin_tower_0", "circle_top_0", "pond_top_0", "pond_swa_0", "arch_top_0", "stump_big_0", "bone_pit_0"]:
				var f1 := tex_fp(nm1)
				var sp1 := free_spot(pc1, f1)
				print("LAND ", nm1, " fp=", f1, " spot=", sp1)
				pc1 += Vector2i(8, 0)
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--roadtest") or OS.get_cmdline_user_args().has("--roadshot"):
		tgs += 1
		if tgs == 5:
			var road_failures := RoadNetwork.test(self)
			if OS.get_cmdline_user_args().has("--roadshot"):
				if road_failures > 0:
					get_tree().quit(1)
				else:
					RoadNetwork.reveal_map(self)
			else:
				get_tree().quit(1 if road_failures > 0 else 0)
		if OS.get_cmdline_user_args().has("--roadshot") and tgs == 35:
			var road_shot_path := "user://roadmap.png"
			get_viewport().get_texture().get_image().save_png(road_shot_path)
			print("ROADSHOT UI ", ProjectSettings.globalize_path(road_shot_path))
			get_tree().quit()
	if OS.get_cmdline_user_args().has("--gatetest"):
		_gatetest()
	if OS.get_cmdline_user_args().has("--padgame"):
		_padgame()
	if OS.get_cmdline_user_args().has("--padtest"):
		_pad_test()
	if OS.get_cmdline_user_args().has("--zoomtest"):
		_zoom_test()
	if OS.get_cmdline_user_args().has("--menus"):
		_menus_test()
	if OS.get_cmdline_user_args().has("--scale"):
		_scale_test()
	if OS.get_cmdline_user_args().has("--spike"):
		_spike()
	if OS.get_cmdline_user_args().has("--perf"):
		_perf()
	if OS.get_cmdline_user_args().has("--selftest8"):
		_selftest8()
	if OS.get_cmdline_user_args().has("--selftest7"):
		_selftest7()
	if OS.get_cmdline_user_args().has("--selftest6"):
		_selftest6()
	if OS.get_cmdline_user_args().has("--selftest5"):
		_selftest5()
	if OS.get_cmdline_user_args().has("--selftest4"):
		_selftest4()
	if OS.get_cmdline_user_args().has("--selftest3"):
		_selftest3()
	if OS.get_cmdline_user_args().has("--selftest2"):
		_selftest2()
	if OS.get_cmdline_user_args().has("--selftest"):
		_selftest()
	var now := Time.get_ticks_msec()
	var real := (now - last_ms) / 1000.0
	last_ms = now
	if Tutorial.frozen != null and (not is_instance_valid(Tutorial.frozen) or state != "play"):
		Tutorial.unfreeze()
	if Tutorial.frozen != null:
		real = 0.0      # tempo fermo: nemmeno orologi e orde avanzano
	t += real
	if Tutorial.frozen != null:
		Engine.time_scale = Tutorial.STOP
	elif hitstop_t > 0.0:
		hitstop_t -= real
		Engine.time_scale = 0.2
	else:
		Engine.time_scale = debug_speed      # 1, o 4 con TEMPO DI GIOCO x4 del menu debug
	if skin is W3DSkin and (skin as W3DSkin).fpv:      # in prima persona il mouse e' della mira, ma nei menu serve il puntatore
		var nei_menu: bool = inv_open or state in ["pause", "debug", "dialog", "story", "map", "journal", "bestiary", "menu", "options", "controls", "remap", "travel", "craft", "pick", "alba", "results"]
		if nei_menu and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if use_pad else Input.MOUSE_MODE_VISIBLE
		elif not nei_menu and state == "play" and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	msg_t -= real
	if over_t > 0.0:
		over_t -= real
	if state == "dying":
		death_t -= real
		if death_t <= 0.0:
			if NightDebt.active:
				NightDebt.morto(self)
			elif run_mode and run_revives <= 0:
				end_run(false)
			else:
				if run_mode:
					run_revives -= 1
				respawn()
	if state == "win" and over_t <= 0.0 and Input.is_action_just_pressed("restart") and not run_mode:
		new_cycle()
	if run_mode and player != null and state == "play" and area == "world":
		run_update(real)
	ricarica_chrono(real)
	if chain > 0 and state == "play":
		chain_t -= real
		if chain_t <= 0.0:
			chain = 0
	# ambiente per regione
	if player != null and area == "world":
		var pc := Vector2i(floori(player.position.x / Game.TS), floori(player.position.y / Game.TS))
		if inb(pc):
			var bi: int = biome[idx(pc)]
			if bi != cur_bio:
				cur_bio = bi
				sfx_node.ambient(str(bi))
				amb_target = Game.BIO[bi]["amb"]
				if state == "play" and not side_scroll_active:
					say(Game.BIO[bi]["n"])
	if player != null and state == "play" and area != "" and ufo == null:
		if Engine.get_process_frames() % 4 != 0:
			pass      # basta uno sguardo ogni quattro fotogrammi
		elif not free_at(player.position, player.radius):
			stuck_t += real * 4.0
			if stuck_t > 0.4:
				var pc2 := Vector2i(floori(player.position.x / Game.TS), floori(player.position.y / Game.TS))
				player.position = cell_pos(free_near(pc2))
				stuck_t = 0.0
		else:
			stuck_t = 0.0
	if fog_mat != null and player != null:
		var ft := 0.0
		if area == "world" and cur_bio >= 0 and cur_bio < FOG_BIO.size():
			ft = FOG_BIO[cur_bio]
		elif area != "" and area != "world":
			ft = 0.12
		fog_d = lerpf(fog_d, ft, 1.0 - exp(-real * 1.2))
		fog_mat.set_shader_parameter("dens", fog_d)
		fog_mat.set_shader_parameter("cam", player.cam.get_screen_center_position())
		fog_mat.set_shader_parameter("zoom", player.cam.zoom.x)
		fog_rect.visible = fog_d > 0.01 and not pf_nofog
	if player != null and state == "play" and area == "world":
		day_t = fposmod(day_t + real / DAY_LEN, 1.0)
		Anomalie.tick(self)         # a ogni alba una regola cambia per il giorno (anomalie.gd)
	update_weather(real)
	var bk: float = BRIGHT[clampi(int(settings["bright"]), 0, 5)]
	var tgt := Color(minf((amb_target.r * 1.32 + 0.035) * bk, 1.0), minf((amb_target.g * 1.34 + 0.04) * bk, 1.0), minf((amb_target.b * 1.45 + 0.05) * bk, 1.0))
	if area == "world":
		var dl := day_light()
		var dk := lerpf(0.52, 1.08, dl)
		if weather in ["rain", "storm"]:
			dk *= 0.88
		var nt := Color(0.8, 0.87, 1.2).lerp(Color.WHITE, dl)
		tgt = Color(minf(tgt.r * dk * nt.r, 1.0), minf(tgt.g * dk * nt.g, 1.0), minf(tgt.b * dk * nt.b, 1.0))
	if area == "world":
		tgt = tgt * Chrono.world_tint()   # l'era cambia il colore del mondo
	if ground_only:
		tgt = Color.WHITE
		cm.color = Color.WHITE
	cm.color = cm.color.lerp(tgt, 1.0 - exp(-real * 1.6))
	if player != null and state == "play" and not side_scroll_active and ufo == null:
		var dt_necro := get_process_delta_time()
		prompt = ""
		prompt2 = ""
		near_obj = null
		var bd := 22.0
		for p in props:
			if not INTERACT.has(p.kind):
				continue
			var pp: Vector2 = p.position
			if p.kind == "gate_top":
				pp = cell_pos(p.cell + Vector2i(0, 1))
			elif p.kind == "stairs_top":
				pp = cell_pos(p.cell + Vector2i(1, 1))
			elif p.kind == "bed_top":
				pp = p.position + Vector2(16, -10)
			if INTERACT.has(p.kind) and not p.has_meta("rintanato") and pp.distance_to(player.position) < bd:
				bd = pp.distance_to(player.position)
				near_obj = p
		for v in villagers:
			if v.visible and v.position.distance_to(player.position) < bd:
				bd = v.position.distance_to(player.position)
				near_obj = v
		if Campaign.at_staff(self):      # il bastone piantato ha la precedenza su chi sta li' intorno
			near_obj = null
			prompt = ("A  " if use_pad else "E  ") + "RIPRENDI IL BASTONE"
		if ForgeColpo.azione(self) != "":      # rampino, manometri, deposito: il colpo alle Forge
			near_obj = null
			prompt = ForgeColpo.tasto(self) + ForgeColpo.azione(self)
		if CastelMalora.azione(self) != "":      # porte, documenti, armadi: Castel Malora
			near_obj = null
			prompt = ("A  " if use_pad else "E  ") + CastelMalora.azione(self)
		if Voce.azione(self) != "":      # il sussurro e la leva: «La voce eri tu»
			near_obj = null
			prompt = ("A  " if use_pad else "E  ") + Voce.azione(self)
		if near_obj != null:
			match near_obj.kind:
				"bonfire":
					prompt = "E  DORMI QUI" if near_obj.lit else "E  ALLESTISCI IL CAMPO"
					if Story.blocks_fire(self, near_obj):
						prompt = "FALO' SPENTO: IL VILLAGGIO E' INVASO"
					elif camps_locked():
						prompt = "PRIMA LIBERA IL VILLAGGIO"
				"dig":
					prompt = "E  SCAVA"
				"bed_top":
					prompt = "E  DORMI NEL LETTO"
				"elder", "npc":
					prompt = "E  PARLA"
					if near_obj.kind == "npc" and near_obj.npc_id == "scritta":
						prompt = "E  LEGGI"
					elif near_obj.kind == "npc" and near_obj.npc_id == "pensiero":
						prompt = "E  INTERROGA"
				"door":
					prompt = "E  ENTRA"
				"exit":
					prompt = "E  ESCI"
				"loot":
					var it: Dictionary = near_obj.item
					if it["k"] == "shard":
						prompt = ""
					elif it["k"] == "relic":
						prompt = "E  PRENDI  RELIQUIA: %s" % Relics.info(str(it["id"]))["n"]
						prompt2 = str(Relics.info(str(it["id"]))["d"])
					elif it["k"] == "tome":
						prompt = "E  IMPARA  Tomo: %s" % Loc.t(str(Rpg.SPELLS[it["s"]]["n"]))
						prompt2 = str(Rpg.SPELLS[it["s"]]["d"]).to_upper()
					else:
						prompt = "E  PRENDI  %s  [%s]" % [Rpg.wname(it), Rpg.RARITY[int(it["r"])]["n"]]
						prompt2 = Rpg.wdesc(it)
				"res_erba", "res_fungo", "res_legna", "res_minerale":
					prompt = "E  RACCOGLI " + str(MAT_NAMES[str(near_obj.kind).substr(4)])
				"villager":
					prompt = "E  PARLA"
				"qitem":
					prompt = "E  RACCOGLI"
				"gate_top":
					prompt = "E  APRI IL CANCELLO"
					if Campaign.has_grapple(self) and near_obj.dest in ["g_forge", "g_bosco"] and player.position.x < (near_obj.cell.x + 0.5) * Game.TS:
						prompt = "E  LANCIA IL RAMPINO"
				"stairs_top":
					prompt = "E  SCENDI LA SCALA"
				"bell":
					prompt = "E  SUONA LA CAMPANA (SFIDA)"
				"shrine":
					prompt = "E  L'ALTARE E' SAZIO" if near_obj.opened else "E  OFFRI %d ISTANTI (RELIQUIA)" % int(near_obj.item.get("cost", 200))
				"key":
					prompt = "E  PRENDI LA CHIAVE DEI SIGILLI"
				"lever":
					prompt = "E  TIRA LA LEVA"
				"portal":
					prompt = "E  ESCI" if near_obj.dest == "world" else ("E  ENTRA" if near_obj.dest != "dF" or guardians >= 3 else "E  SIGILLATO")
					if TemporalLocks.door_sealed(self, near_obj.dest):
						prompt = "E  SIGILLO TEMPORALE"
			if use_pad and prompt.begins_with("E  "):
				prompt = "A  " + prompt.substr(3)
			if Input.is_action_just_pressed("interact"):
				interact(near_obj)
		elif prompt == "" and Gesti.azione(self) != "":      # torce, corde, coperchi, campane
			prompt = ("A  " if use_pad else "E  ") + Gesti.azione(self)
			if Input.is_action_just_pressed("interact"):
				Gesti.premi(self)
		Necro.step(self, dt_necro, near_obj == null and prompt == "")
		CaneAlleato.step(self, dt_necro)
		CosaBoss.step(self, dt_necro)
		PaeseVivo.step(self, dt_necro)
		ForgeColpo.step(self, dt_necro)
		CastelMalora.step(self, dt_necro)
		Voce.step(self, dt_necro)
		Tempo.step(self, dt_necro)
		Debito.step(self, dt_necro)
		IndiziSignore.step(self, dt_necro)
		Sorprese.step(self, dt_necro)
		FinaliCine.ottavia(self)
		Stealth.step(self, dt_necro)
		SealOne.update(self, dt_necro)
		Rewind.step(self, dt_necro)
		if lock_pos.x > -9000.0 and lock_pos.distance_to(player.position) > 30.0:
			lock_pos = Vector2(-9999.0, -9999.0)
		if auto_doors and lock_pos.x < -9000.0:
			if area == "world":
				for d in doors:
					var dp: Vector2 = d["pos"]
					var dy: float = player.position.y - dp.y
					var inside: bool = absf(player.position.x - dp.x) < float(d["hw"]) and dy > 0.0 and dy < 15.0
					if d.has("r"):
						inside = player.position.distance_to(dp) < 11.0
					if inside:
						var lk := door_lock_msg(str(d["dest"]))
						if lk != "":
							say(lk)
							lock_pos = dp
							break
						returns[d["dest"]] = d["cell"]
						change_area(d["dest"])
						break
			elif area.begins_with("int|"):
				if player.position.distance_to(cell_pos(exit_cell)) < 9.0:
					change_area("world")
		if stain != null and stain.position.distance_to(player.position) < 20.0:
			var sg: int = stain_data["souls"]
			player.souls += sg
			popup(player.position + Vector2(0, -18), "+%d" % sg, Color(0.5, 1, 0.8))
			var lost: Dictionary = stain_data.get("relics", {})
			if lost.size() > 0:
				for rk2 in lost:
					relic_gain(rk2, int(lost[rk2]))
				player.apply_stats()
				say("RIPRENDI GLI ISTANTI E LE RELIQUIE PERDUTE")
			stain.queue_free()
			stain = null
			stain_data = {}
			persist.erase("macchia")
		boss = null
		for e in enemies:
			if e.awake and (e.is_boss or (e.champ and e.position.distance_to(player.position) < 170.0)):
				boss = e
				break
		Coinop.guarda(self, boss)
	if player != null:
		shake_v *= pow(0.02, real)
		# la telecamera si allinea ai pixel interi: terreno e oggetti restano fermi l'uno rispetto all'altro
		player.cam.position = player.cam.position.lerp(Vector2.ZERO, 1.0 - pow(0.08, real))
		var cam_base: Vector2 = player.cam.get_screen_center_position() - player.cam.offset
		var cam_snap: Vector2 = cam_base.round() - cam_base
		var cam_shk := (Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake_v).round() if shake_v > 0.4 else Vector2.ZERO
		player.cam.offset = cam_snap + cam_shk
		if not side_scroll_active and ufo == null:
			for p in props.filter(func(x): return x.kind == "loot" or x.kind == "chest") if Engine.get_process_frames() % 3 == 0 else []:
				if p.kind == "loot" and p.item.get("k", "") == "shard" and p.position.distance_to(player.position) < 34.0:
					take_item(p)
					continue
				if p.kind == "chest" and not p.opened and p.position.distance_to(player.position) < 14.0:
					p.opened = true
					persist["opened"][key(p.cell)] = true
					if p.has_meta("poi") and str(p.get_meta("poi")) != "":
						poi_bonus(str(p.get_meta("poi")), p.position)
					p.spr.modulate = Color(0.5, 0.45, 0.55)
					burst(p.position, Color(1, 0.8, 0.3), 20, 60.0, 0.6)
					chest_loot(p)
	if player != null and state == "play" and area == "world":
		stream_update()
		if not side_scroll_active:
			spawn_t -= real
			if spawn_t <= 0.0:
				spawn_t = 0.5
				spawn_tick()
				if ufo == null:
					poi_tick()
					world_event_update(0.5)
	if player != null and state == "play" and not testing:
		Chrono.played += real
	if player != null and state == "play" and not side_scroll_active and ufo == null:
		quest_update()
		journey_update()
		respawn_fix_update(get_process_delta_time())
	if player != null and state == "play" and area == "world" and not side_scroll_active and ufo == null:
		arena_update(real)
	if ufo != null and state == "play":
		update_minimap(real)
	if player != null and state == "play" and not side_scroll_active and ufo == null:
		wake_t -= real
		if wake_t <= 0.0:
			wake_t = 0.15
			var vista := Gesti.vista(self)      # al buio lo notano tardi (gesti.gd)
			for en in enemies:
				if not en.awake and not en.has_meta("ronda") and en.position.distance_squared_to(player.position) < 12100.0 * vista / (player.cam.zoom.x * player.cam.zoom.x):
					en.awake = true
					en.set_process(true)
			for cr in critters:
				cr.set_process(cr.position.distance_squared_to(player.position) < 160000.0)
		collect_pages()
		update_minimap(real)
		horde_update(real)
		inv_pad_update(real)
	if side_scroll_active:
		_side_scroll_update(real)
	if Engine.get_process_frames() % 2 == 0:
		if Engine.get_process_frames() % 120 == 0:
			flick = flick.filter(func(fe): return is_instance_valid(fe[0]))       # luci di oggetti rimossi
		for f in flick:
			if not is_instance_valid(f[0]):
				continue
			f[2] += real * 22.0
			(f[0] as PointLight2D).energy = f[1] * (1.0 + sin(f[2]) * 0.07 + sin(f[2] * 2.7) * 0.05 + randf() * 0.04)
	if Engine.get_process_frames() % 6 == 0 and player != null:
		cull_lights()


## IL CAMPANILE ALTO, a ovest della cattedrale: intero, con la porta a sud. E' la torre della scalata dell'Atto II.
func torre_rect() -> Rect2i:
	var c := cathedral_rect()
	return Rect2i(c.position + Vector2i(-14, c.size.y - TORRE_FP.y), TORRE_FP)


func torre_centro() -> Vector2:
	return Vector2(torre_rect().position) + Vector2(TORRE_FP) * 0.5


## dove si arriva: davanti alla porta, a sud della torre
func torre_cell() -> Vector2i:
	return torre_rect().position + Vector2i(TORRE_FP.x / 2, TORRE_FP.y + 3)


func clear_torre_site() -> void:
	var site := torre_rect().grow(3)
	for y in range(site.position.y, site.end.y):
		for x in range(site.position.x, site.end.x):
			var c := Vector2i(x, y)
			if inb(c) and x > 2 and y > 2 and x < Game.MW - 3 and y < Game.MH - 3 and water[idx(c)] == 0:
				grid[idx(c)] = 1
				ovr[idx(c)] = 1


func place_torre() -> void:
	var c := torre_rect().position
	world_has_torre = try_place("belltower_top", c) != null
	if world_has_torre:
		for y in TORRE_FP.y:
			for x in TORRE_FP.x:
				block.erase(c + Vector2i(x, y))
		for y in range(2, 7):
			for x in range(2, 7):
				block[c + Vector2i(x, y)] = true
	else:
		print("TORRE: spazio occupato a ", c)
