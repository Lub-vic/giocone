class_name CastelMalora
extends Node2D
## CASTEL MALORA, «L'ORA FERMA»: missione secondaria d'esplorazione e paura nel castello in rovina.
## Fuori e' un rudere, dentro e' ancora la notte in cui il barone ha fatto fermare l'ora per non perdere la figlia: finche'
## l'orologio della torre sta fermo la' dentro nessuno muore, nessuno guarisce, nessuno se ne va.
## L'area e' la scena scenes/aree/castello.tscn (castello_costruisci.gd la scrive una volta, poi si cambia nell'editor); il nodo
## Malora ha i punti della storia (meta k). Qui stanno le regole:
##  - porte chiuse a chiave che si aprono a mano a mano; una stanza sicura dove il maggiordomo non entra;
##  - chi cade si rialza dopo RIALZO secondi (senza dare altri istanti);
##  - FEDELE, IL MAGGIORDOMO: non si puo' uccidere. Fa la ronda, sente e vede, insegue piu' piano di Kilgore; si perde
##    chiudendosi in un armadio senza farsi vedere, si attira altrove coi cordoni della servitu'; cade in ginocchio e si rialza;
##  - tre pezzi (lancetta delle ore, lancetta dei minuti, chiave di carica) da riportare all'orologio: scocca la mezzanotte,
##    i morti cadono e il maggiordomo torna mortale. Quello e' lo scontro finale.
## Stato: persist["castello_malora"] = {"ha": oggetti, "aperte": porte, "fatti": eventi, "viste": stanze}.

const AREA := "castello"
const SCENA := "res://scenes/aree/castello.tscn"
const DUN := {"n": "CASTEL MALORA", "rows": [0], "boss": "", "rooms": 28, "mult": 1.6, "bio": 4, "amb": Color(0.17, 0.16, 0.24), "mw": 154, "mh": 84}
const KEY := "castello_malora"
const BOSS := "boss_malora"
const SERVO := "maggiordomo"
const RIALZO := 45.0               # secondi prima che un caduto si rialzi
const GINOCCHIO := 14.0            # quanto resta giu' il maggiordomo
const PASSO := 30.0                # px/s: di ronda, verso un rumore, all'inseguimento (Kilgore fa 82)
const PASSO_RUMORE := 46.0
const PASSO_CACCIA := 61.0
const VISTA := 118.0
const VICINO := 24.0               # px: da quanto si usa una cosa
const SICURA := 7
const TORRE := 13
const ORIGINI := [Vector2(4, 4), Vector2(80, 4), Vector2(4, 54)]      # dove comincia ogni piano nella scena: togliendola, i tre piani si sovrappongono (come in castello_costruisci.gd)
const ORDINE := ["annegato", "bruciato", "sposa", "cane"]      # chi ha freddo, chi ha caldo, chi aspetta, chi non e' solo

const CHIAVI := {
	"ch_biblioteca": ["CHIAVE COL CALAMAIO", "UNA CHIAVE D'OTTONE COL CALAMAIO INCISO. DEVE APRIRE UNA STANZA DI LIBRI."],
	"ch_piano": ["CHIAVE DEL PIANO NOBILE", "LA CHIAVE DEL CANCELLETTO IN CIMA ALLO SCALONE."],
	"ch_cappella": ["CHIAVE DELLA CAPPELLA", "UN PANNELLO DELLA SPINETTA SI E' APERTO DA SOLO. DENTRO C'E' LA CHIAVE DELLA CAPPELLA, FREDDA COME SE FOSSE STATA FUORI TUTTA LA NOTTE."],
	"ch_cantina": ["CHIAVE DELLA CANTINA", "LA CHIAVE DELLA BOTOLA IN CUCINA. LA BARONESSA LA TENEVA SOTTO IL CUSCINO."],
	"ch_ottavia": ["CHIAVE DELLA STANZA DI OTTAVIA", ""],
	"ch_cripta": ["CHIAVE DELLA CRIPTA", "ERA SOTTO IL PIEDE DELLA STATUA VELATA. QUALCUNO L'HA NASCOSTA A CHI SAREBBE VENUTO A PREGARE."],
	"spartito": ["LO SPARTITO DI OTTAVIA", "\"NINNA NANNA PER LA SPINETTA\". IN FONDO, A MATITA: LA MAMMA DICE CHE SE LA SUONO TUTTA SI APRE IL CASSETTO SEGRETO."],
	"minuti": ["LA LANCETTA DEI MINUTI", "LA USAVANO PER TAGLIARE LA TORTA. E' TROPPO LUNGA PER ESSERE UN COLTELLO."],
	"ore": ["LA LANCETTA DELLE ORE", "ERA LA SPADA DI UN CAVALIERE DI STRACCI. SULL'ACCIAIO C'E' SCRITTO XII."],
	"carica": ["LA CHIAVE DI CARICA", "ERA FRA LE SUE MANI. SENZA QUESTA L'OROLOGIO NON PUO' RIPARTIRE."],
}
const DOCUMENTI := {
	"invito": ["UN INVITO", "\"IL BARONE ANSALDO DI MALORA VI ASPETTA PER I NOVE ANNI DELLA FIGLIA OTTAVIA. SI CENA ALLE NOVE, LA TORTA A MEZZANOTTE. NON PORTATE FIORI.\" IL FOGLIO E' NUOVO, L'INCHIOSTRO ANCORA UMIDO."],
	"governante": ["QUADERNO DELLA GOVERNANTE", "OGNI SERA OTTAVIA SALUTA GLI ANTENATI IN GALLERIA, SEMPRE NELLO STESSO ORDINE O NON DORME: PRIMA CHI HA FREDDO, POI CHI HA CALDO, POI CHI ASPETTA, POI CHI NON E' SOLO. IL PADRE NO: \"LUI LO SALUTO DI PERSONA\". NELLA MIA STANZA FEDELE NON ENTRA, GLIEL'HO FATTO GIURARE. CHI HA PAURA VENGA QUI."],
	"cuoco": ["CONTI DI CUCINA", "HO TAGLIATO UNA MANO AL GARZONE, PER SBAGLIO, E NON E' USCITO SANGUE. LA MANO SI MUOVEVA. CHI CADE QUI DENTRO SI RIALZA, SEMPRE, E OGNI VOLTA CON MENO GENTILEZZA. TUTTI GLI OROLOGI SONO FERMI A UN MINUTO DA MEZZANOTTE. L'UNICO CHE CAMMINA E' NEL TASCHINO DI FEDELE: SE SENTI TICCHETTARE, SPOSTATI."],
	"orologiaio": ["LETTERA DELL'OROLOGIAIO DI VESPRA", "BARONE, L'OROLOGIO E' FERMO E CON LUI L'ORA. FINCHE' NON RIPARTE, DENTRO QUESTE MURA NON SI MUORE. MA NON SI GUARISCE, NON SI DORME E NON SI ESCE. HO SMONTATO LE DUE LANCETTE E LA CHIAVE DI CARICA E LE HO DATE A TRE PERSONE DIVERSE, PERCHE' NESSUNO POSSA FARLO RIPARTIRE DA SOLO. NEMMENO VOI. PERDONATEMI."],
	"medico": ["REFERTO DEL MEDICO", "TOSSE DI CENERE, POLMONI DI CARTA. HO DETTO AL BARONE: UN'ORA, FORSE DUE. MI HA RISPOSTO CHE UN'ORA SI PUO' FAR DURARE. NON SONO POTUTO TORNARE A CASA: IL PORTONE DA' SEMPRE SULLA STESSA NOTTE. HO MESSO VIA LO SPARTITO DELLA BAMBINA, LA MUSICA MI FACEVA TROPPO MALE."],
	"baronessa": ["LETTERA MAI SPEDITA", "ANSALDO NON ENTRA PIU' NELLA STANZA DI OTTAVIA. DICE CHE DORME E NON VUOLE SVEGLIARLA. IO SONO ENTRATA. IL LETTO E' FATTO. HO CHIESTO A FEDELE DOV'E' MIA FIGLIA E LUI MI HA VERSATO IL TE'. LA CHIAVE DELLA CANTINA LA TENGO IO, SOTTO IL CUSCINO: IN FONDO ALLA CANTINA C'E' LA CRIPTA."],
	"ottavia": ["DIARIO DI OTTAVIA", "OGGI COMPIO NOVE ANNI. FEDELE MI HA REGALATO UNA SPADA VERA PER IL CAVALIERE DI STRACCI, DICE CHE E' DI UN GIGANTE CHE SEGNA LE ORE. HO TOSSITO TANTO. PAPA' PIANGE DI NASCOSTO. SE DIVENTO UN FANTASMA VOGLIO ESSERNE UNO GENTILE."],
	"cappellano": ["REGISTRO DELLA CAPPELLA", "OTTAVIA DI MALORA, ANNI NOVE. MORTA ALLE UNDICI E QUARANTANOVE. L'OROLOGIO E' STATO FERMATO ALLE UNDICI E CINQUANTANOVE. DIECI MINUTI. L'HO DETTO A FEDELE. MI HA CHIESTO DI NON DIRLO A NESSUN ALTRO, E HA CHIUSO LA PORTA DA FUORI."],
	"becchino": ["UN FOGLIO INCHIODATO", "TRE BARE ORDINATE, TRE BARE FATTE. NESSUNO LE USA. UNA E' PICCOLA E BIANCA: QUELLA L'HA PORTATA GIU' FEDELE, DA SOLO, SENZA LANTERNA. DA ALLORA IN CANTINA NON CI SCENDE PIU'."],
	"visitatore": ["MEMORIA DEL BARONE", "E' VENUTO UN VIAGGIATORE VESTITO DI NERO, COL CAPPUCCIO BASSO. SAPEVA DELLA TOSSE DI OTTAVIA PRIMA DEL MEDICO. MI HA SCRITTO SU UN FOGLIO COME SI FERMA UN'ORA E NON HA VOLUTO DENARO: \"PAGHERA' QUALCUN ALTRO\". GLI HO CHIESTO CHI. HA RISPOSTO: \"UNO CHE ANCORA NON MI CONOSCE\". IL FOGLIO E' QUI SOTTO."],
	"fedele": ["BIGLIETTO NELLA CRIPTA", "SIGNORINA, IL SIGNOR BARONE HA FERMATO IL MONDO PER VOI E SIETE ARRIVATA PRIMA. NON HO TROVATO IL MODO DI DIRGLIELO. FINCHE' L'OROLOGIO TACE LUI PUO' CREDERE CHE DORMIATE. LASCIO A VOI LA CHIAVE. NESSUNO OSERA' PRENDERVELA. FEDELE."],
}

static var dati := {}
static var istanza: CastelMalora

var main
var vista: Node3D
var clock := 0.0
var astar: AStarGrid2D
var porte := {}                    # nome -> {"celle", "ante", "pos", "chiave", "apri" 0..1}
var veli: Array = []               # il buio sopra ogni stanza
var stanza := 0
var coda: Array = []               # cose da fare finito il dialogo
var ritratti: Array = []           # quelli salutati, in ordine
var caduti: Array = []             # {"k","pos","mult","t","nodo"}
var cose := {}                     # nome del punto -> nodo 3D (documenti, oggetti, figure)
var mani := {}                     # le lancette sul quadrante
var nascosto := {}
var fedele: Enemy
var f_stato := "ronda"             # ronda, rumore, caccia, cerca, giu
var f_meta := Vector2.ZERO
var f_t := 0.0
var f_perso := 0.0
var f_i := 0
var f_via: PackedVector2Array = []
var f_via_t := 0.0
var f_passo := 0.0
var f_cd := 0.0
var f_colpo := false
var f_corpo: Node3D
var f_luce: OmniLight3D
var f_lontano := 0.0
var f_segue := -1.0                # secondi prima che arrivi dalle scale
var f_scala := Vector2.ZERO
var b_t := 0.0                     # lo scontro finale
var b_mossa := ""
var b_n := 0
var b_dir := Vector2.ZERO
var b_fase := 0
var rintocchi := -1.0
var b_ultima := ""              # l'ultima mossa da lontano
var bimba: Node3D
var bimba_t := 0.0
var buio_t := 0.0
var vivi: Array = []               # bambole, cavallo, sedia a rotelle: {"n", "moto", "p", "yaw", "fuori"}
var luna: Array = []               # la luce delle finestre a terra: [materiale, stanza, posizione]
var _rect: ColorRect
var _mat: ShaderMaterial
var _tic := 0.0
var _controlla := 0.0
var ciechi := false                # prove: il maggiordomo non vede


# ------------------------------------------------------------------ i dati della scena
static func carica() -> Dictionary:
	if not dati.is_empty():
		return dati
	dati = {"punti": [], "stanze": [], "nomi": []}
	if not ResourceLoader.exists(SCENA):
		return dati
	var r := (load(SCENA) as PackedScene).instantiate()
	dati["nomi"] = r.get_meta("stanze_nomi", [])
	dati["stanze"] = r.get_meta("rooms", [])
	dati["passaggi"] = r.get_meta("passaggi", [])
	dati["smussi"] = r.get_meta("look_smussi", [])
	var g := r.get_node_or_null("Malora")
	if g != null:
		for n in g.get_children():
			if not (n is Node3D) or not (n as Node3D).visible:
				continue
			var p := {"yaw": (n as Node3D).rotation.y}
			for mk in n.get_meta_list():
				p[str(mk)] = n.get_meta(mk)
			p["pos"] = Vector2((n as Node3D).position.x, (n as Node3D).position.z) * 16.0
			dati["punti"].append(p)
	r.free()
	return dati


static func punti(k: String) -> Array:
	return (carica()["punti"] as Array).filter(func(p): return p["k"] == k)


static func punto(nome: String) -> Dictionary:
	for p: Dictionary in carica()["punti"]:
		if p["nome"] == nome:
			return p
	return {}


static func stato(m) -> Dictionary:
	if not m.persist.has(KEY):
		m.persist[KEY] = {"ha": {}, "aperte": {}, "fatti": {}, "viste": {}}
	return m.persist[KEY]


static func fatto(m, k: String) -> bool:
	return m.persist.has(KEY) and (m.persist[KEY]["fatti"] as Dictionary).has(k)


static func ha(m, k: String) -> bool:
	return m.persist.has(KEY) and (m.persist[KEY]["ha"] as Dictionary).has(k)


static func _celle_porta(p: Dictionary) -> Array:
	var q: Vector2 = p["pos"] / 16.0
	if absf(sin(float(p["yaw"]))) < 0.7:      # due celle affiancate in x
		return [Vector2i(roundi(q.x) - 1, floori(q.y)), Vector2i(roundi(q.x), floori(q.y))]
	return [Vector2i(floori(q.x), roundi(q.y) - 1), Vector2i(floori(q.x), roundi(q.y))]


static func piano(p: Vector2) -> int:
	return 2 if p.y >= 52.0 * 16.0 else (0 if p.x < 76.0 * 16.0 else 1)


# ------------------------------------------------------------------ dal gioco
## main.build_area
static func genera(m) -> void:
	dati = {}
	carica()
	m.dun = DUN
	if not m.area_da_scena(AREA):
		push_error("CastelMalora: manca " + SCENA)
	m.carved.clear()
	var st := stato(m)
	for p: Dictionary in punti("porta"):
		if not (st["aperte"] as Dictionary).has(p["nome"]):
			for c: Vector2i in _celle_porta(p):
				m.block[c] = true
	if fatto(m, "fine"):
		_vuota(m)


## finita la storia non c'e' piu' nessuno
static func _vuota(m) -> void:
	for e in m.enemies.duplicate():
		if is_instance_valid(e):
			e.queue_free()
	m.enemies.clear()
	m.spawns.clear()


## a ogni fotogramma di gioco (main.gd, accanto a ForgeColpo.step)
static func step(m, dt: float) -> void:
	if istanza != null and not is_instance_valid(istanza):
		istanza = null
	if m.area != AREA:
		if istanza != null:
			istanza.queue_free()
			istanza = null
		CastelloIngresso.step(m, dt)
		return
	if istanza != null or m.state != "play":
		return
	var f := CastelMalora.new()
	f.main = m
	f.process_priority = 100
	m.ents.add_child(f)
	istanza = f


static func azione(m) -> String:
	if m.area == "world":
		return CastelloIngresso.azione(m)
	if m.area != AREA or istanza == null or not is_instance_valid(istanza):
		return ""
	return str(istanza._cosa_qui().get("testo", ""))


## main.objective(): dentro il castello comanda il castello
static func obiettivo(m) -> String:
	if fatto(m, "fine"):
		return "CASTEL MALORA: L'ORA E' PASSATA. IL PORTONE E' APERTO"
	if fatto(m, "carica"):
		return "E' MEZZANOTTE: FEDELE ADESSO PUO' MORIRE"
	var n := pezzi(m)
	if n >= 3:
		return "RIPORTA LE LANCETTE E LA CHIAVE ALL'OROLOGIO DELLA TORRE"
	if fatto(m, "quadrante") or n > 0:
		return "FAI RIPARTIRE L'OROLOGIO: TROVA LE LANCETTE E LA CHIAVE DI CARICA (%d / 3)" % n
	if not ha(m, "ch_biblioteca"):
		return "SCOPRI CHE COSA E' SUCCESSO A CASTEL MALORA"
	if not ha(m, "ch_piano"):
		return "UNA CHIAVE COL CALAMAIO: CERCA LA STANZA DEI LIBRI"
	return "SALI AL PIANO NOBILE"


static func pezzi(m) -> int:
	return int(ha(m, "ore")) + int(ha(m, "minuti")) + int(ha(m, "carica"))


## enemy.hurt(): il maggiordomo a zero cade in ginocchio, non muore
static func in_ginocchio(m, e: Enemy) -> void:
	e.hp = e.max_hp
	if istanza != null and is_instance_valid(istanza):
		istanza._giu(e)


## main.enemy_died()
static func caduto(m, e: Enemy) -> void:
	if m.area != AREA or istanza == null or not is_instance_valid(istanza):
		return
	if e.kind == BOSS:
		istanza._vinto(e.position)
	elif not fatto(m, "carica"):
		istanza._a_terra(e)


## chi veste i nemici del castello (W3DSkin._disegno_name): gli invitati e la servitu', non i soliti morti
static func veste(e: Enemy) -> String:
	if e.kind == "zombie":
		return "invitata" if int(e.get_instance_id()) % 2 == 0 else "invitato"
	return "servo" if e.kind == "ghoul" else ""


# ------------------------------------------------------------------ vita del nodo
func _ready() -> void:
	stanza = _stanza_di(main.player.position)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/furtivo_buio.gdshader")
	_mat.set_shader_parameter("forza", 0.0)
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.material = _mat
	_rect.visible = false
	var cl: Node = main.hud.get_parent()
	cl.add_child(_rect)
	cl.move_child(_rect, 0)
	if not _f("entrato"):
		_fatto("entrato")
		coda.append(func(): _parla("KILGORE", "FUORI NON C'E' UN TETTO INTERO. QUI LE CANDELE SONO ACCESE E LA CENA E' IN TAVOLA. E TUTTI GLI OROLOGI SEGNANO UN MINUTO A MEZZANOTTE."))


func _exit_tree() -> void:
	if not nascosto.is_empty() and is_instance_valid(main.player):
		main.player.set_process(true)
		main.player.spr.visible = true
	for n in [vista, _rect]:
		if n != null and is_instance_valid(n):
			n.queue_free()


func _f(k: String) -> bool:
	return fatto(main, k)


func _fatto(k: String) -> void:
	stato(main)["fatti"][k] = true


func _parla(chi: String, testo: String) -> void:
	StoryBeats.speak(main, chi, testo)


func _stanza_di(p: Vector2) -> int:
	var c := Vector2i((p / 16.0).floor())
	var ss: Array = carica()["stanze"]
	for i in ss.size():
		if (ss[i] as Rect2i).has_point(c):
			return i
	return -1


func _process(dt: float) -> void:
	if main == null or main.area != AREA or not (main.skin is W3DSkin):
		return
	clock += dt
	if vista == null:
		_costruisci_vista(main.skin)
		_griglia()
	_vista(dt)
	if main.state != "play":
		return
	if not coda.is_empty():
		(coda.pop_front() as Callable).call()
		return
	var s := _stanza_di(main.player.position)
	if s >= 0 and s != stanza:
		stanza = s
		_entra(s)
	if stanza >= 0:
		stato(main)["viste"][str(stanza)] = true
	buio_t = maxf(0.0, buio_t - dt)
	if not nascosto.is_empty():
		_dentro_armadio()
	_eventi(dt)
	_addormenta(dt)
	_rialzi(dt)
	_maggiordomo(dt)
	_rintocca(dt)
	if Input.is_action_just_pressed("interact"):
		usa()


# ------------------------------------------------------------------ porte e percorsi
func _griglia() -> void:
	astar = AStarGrid2D.new()
	astar.region = Rect2i(0, 0, Game.MW, Game.MH)
	astar.cell_size = Vector2(16, 16)
	astar.offset = Vector2(8, 8)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	for y in Game.MH:
		for x in Game.MW:
			var c := Vector2i(x, y)
			astar.set_point_solid(c, not main.is_floor(c) or main.block.has(c))
	var r: Rect2i = carica()["stanze"][SICURA]
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			astar.set_point_solid(Vector2i(x, y), true)
	for p: Dictionary in punti("porta"):      # quelle non a chiave le apre anche lui
		if _serve_chiave(p) == "" and p["nome"] != "stanza_governante":
			for c: Vector2i in _celle_porta(p):
				astar.set_point_solid(c, false)


func _aperta(p: Dictionary) -> bool:
	return (stato(main)["aperte"] as Dictionary).has(p["nome"])


## cio' che manca per aprirla ("" = niente)
func _serve_chiave(p: Dictionary) -> String:
	if _aperta(p) or _f("fine"):
		return ""
	if int(p.get("chiavistello", -1)) >= 0:
		return "" if stanza == int(p["chiavistello"]) else "chiavistello"
	var k := str(p.get("chiave", ""))
	return "" if k == "" or ha(main, k) else k


func apri_porta(p: Dictionary, chi := "eroe") -> void:
	if _aperta(p):
		return
	stato(main)["aperte"][p["nome"]] = true
	for c: Vector2i in _celle_porta(p):
		main.block.erase(c)
		if p["nome"] != "stanza_governante":
			astar.set_point_solid(c, false)
	main.snd("porta_chiave" if str(p.get("chiave", "")) != "" and chi == "eroe" else "porta_apre")
	if chi == "eroe":
		main.save_game()


func _chiudi_torre(chiusa: bool) -> void:
	var p := punto("torre")
	for c: Vector2i in _celle_porta(p):
		if chiusa:
			main.block[c] = true
		else:
			main.block.erase(c)
	if chiusa:
		stato(main)["aperte"].erase("torre")
		main.snd("porta_chiude")
	else:
		stato(main)["aperte"]["torre"] = true


# ------------------------------------------------------------------ cio' che si puo' fare da qui
func _cosa_qui() -> Dictionary:
	if main.state != "play":
		return {}
	if not nascosto.is_empty():
		return {"testo": "ESCI DALL'ARMADIO", "p": nascosto, "k": "fuori"}
	var pl: Vector2 = main.player.position
	var best := {}
	var bd := 1e9
	for p: Dictionary in carica()["punti"]:
		var t := _testo(p)
		if t == "":
			continue
		var d := pl.distance_to(p["pos"])
		if p["k"] == "ritratto":
			d = pl.distance_to(p["pos"] + Vector2(0, 14))
		if d < (30.0 if p["k"] in ["porta", "orologio", "barone", "uscita", "scala"] else VICINO) and d < bd:
			bd = d
			best = {"testo": t, "p": p, "k": p["k"]}
	return best


func _testo(p: Dictionary) -> String:
	var n := str(p["nome"])
	match str(p["k"]):
		"porta":
			if _aperta(p):
				return ""
			if n == "torre" and stanza == TORRE and _f("carica") and not _f("fine"):      # da dentro non si scappa; chi e' morto rientra
				return ""
			return "APRI" if _serve_chiave(p) == "" else "PROVA LA PORTA"
		"uscita":
			return "ESCI DAL CASTELLO"
		"scala":
			return str(p["testo"])
		"doc":
			return "LEGGI"
		"oggetto":
			if n == "minuti" and not ha(main, n):
				return "PRENDI IL COLTELLO DELLA TORTA"
			return "PRENDI" if not ha(main, n) else ""
		"premio":
			return "APRI IL COFANO" if not _f("premio_" + n) else ""
		"ritratto":
			return "SALUTA" if not ha(main, "ch_biblioteca") else "GUARDA"
		"spinetta":
			return "SUONA LA NINNA NANNA" if ha(main, "spartito") and not ha(main, "ch_cappella") else ("GUARDA LA SPINETTA" if not ha(main, "ch_cappella") else "")
		"orologio":
			if _f("carica"):
				return ""
			return "GUARDA L'OROLOGIO" if pezzi(main) < 3 else "DAI LA CARICA"
		"nascondi":
			return "NASCONDITI" if not _f("carica") else ""
		"cordone":
			return "TIRA IL CORDONE" if _f("fedele") and not _f("carica") else ""
		"barone":
			return "PARLA AL BARONE" if not _f("fine") else "GUARDA LA POLTRONA"
	return ""


func usa() -> void:
	var q := _cosa_qui()
	if q.is_empty():
		return
	var p: Dictionary = q["p"]
	var n := str(p["nome"])
	match str(q["k"]):
		"fuori":
			_esci_armadio()
		"porta":
			var manca := _serve_chiave(p)
			if manca == "":
				apri_porta(p)
			else:
				main.snd("urto_legno")
				main.say("E' SPRANGATA DALL'ALTRA PARTE" if manca == "chiavistello" else {"ch_biblioteca": "CHIUSA. SULLA SERRATURA C'E' INCISO UN CALAMAIO", "ch_cappella": "CHIUSA A CHIAVE. SULLA SERRATURA C'E' UNA CROCE",
					"ch_ottavia": "CHIUSA A CHIAVE. QUALCUNO HA APPESO UN CARTELLO: \"DORME\"", "ch_cripta": "UNA GRATA CHIUSA A CHIAVE. DI LA' SI VEDONO DELLE TOMBE"}.get(manca, "CHIUSA A CHIAVE"))
		"uscita":
			main.change_area("world")
		"scala":
			_scala(p)
		"doc":
			_fatto("doc_" + n)
			_parla(DOCUMENTI[n][0], DOCUMENTI[n][1])
			if n == "visitatore" and not _f("scrittura"):
				_fatto("scrittura")
				coda.append(func(): _parla("KILGORE", "QUESTA SCRITTURA... LE G SONO STORTE. COME LE MIE."))
		"oggetto":
			_prendi(n)
		"premio":
			_premio(p)
		"ritratto":
			_ritratto(n)
		"spinetta":
			_spinetta()
		"orologio":
			_orologio()
		"nascondi":
			_nasconditi(p)
		"cordone":
			main.snd("malora_cordone")
			main.say("LONTANO SUONA UN CAMPANELLO. FEDELE RISPONDE SEMPRE")
			_rumore(p["pos"])
		"barone":
			_barone()


func _scala(p: Dictionary) -> void:
	var k := str(p.get("chiave", ""))
	if k != "" and not ha(main, k):
		main.snd("urto_metallo")
		main.say("IL CANCELLETTO IN CIMA ALLO SCALONE E' CHIUSO A CHIAVE" if k == "ch_piano" else "LA BOTOLA DELLA CANTINA E' CHIUSA A CHIAVE")
		return
	if p.has("sbarrata") and not _f(str(p["sbarrata"])) and not _f("fine"):
		main.snd("urto_metallo")
		main.say("E' SBARRATA DALL'ALTRA PARTE")
		return
	if p.has("sblocca"):
		_fatto(str(p["sblocca"]))
	var d := punto(str(p["a"]))
	if is_instance_valid(fedele) and f_stato == "caccia" and piano(d["pos"]) < 2:      # se ti stava dietro, arriva anche lui
		f_segue = 5.5
		f_scala = d["pos"]
	main.state = "fade"
	main.snd("roll")
	var tw: Tween = main.create_tween()
	tw.tween_property(main.fade, "color:a", 1.0, 0.3)
	tw.tween_callback(func():
		main.player.position = main.cell_pos(main.free_near(Vector2i(((d["pos"] as Vector2) / 16.0).floor())))
		main.player.cam.reset_smoothing())
	tw.tween_interval(0.15)
	tw.tween_property(main.fade, "color:a", 0.0, 0.4)
	tw.tween_callback(func(): if main.state == "fade": main.state = "play")


func _ottieni(n: String) -> void:
	stato(main)["ha"][n] = true
	main.snd("level")
	if cose.has(n):
		(cose[n] as Node3D).visible = false


func _prendi(n: String) -> void:
	_ottieni(n)
	_parla(CHIAVI[n][0], CHIAVI[n][1])
	match n:
		"ch_piano":
			coda.append(_arriva_fedele)
		"minuti":
			coda.append(_si_alzano)
		"ore":
			coda.append(_candele_spente)
		"carica":
			coda.append(func(): _parla("KILGORE", "MORTA DIECI MINUTI PRIMA CHE FERMASSERO L'ORA. HANNO TRATTENUTO TUTTI, TRANNE LEI."))
			coda.append(_bimba.bind("BimbaCripta"))
	coda.append(main.save_game)


func _premio(p: Dictionary) -> void:
	_fatto("premio_" + str(p["nome"]))
	main.snd("rottura_legno")
	for i in 5:
		main.drop(p["pos"] + Vector2(randf_range(-10, 10), randf_range(4, 12)), "soul", 60)
	main.drop_relic(p["pos"] + Vector2(0, 8))
	if cose.has(p["nome"]):
		(cose[p["nome"]] as Node3D).visible = false
	main.save_game()


# ------------------------------------------------------------------ gli enigmi
func _ritratto(n: String) -> void:
	var testi := {"annegato": "\"CONTE ORLANDO, ANNEGATO NEL SUO FOSSATO\". HA LE LABBRA BLU.", "cane": "\"BARONE UGO E BRICIOLA\". IL CANE E' DIPINTO MEGLIO DI LUI.", "sposa": "\"DONNA ISAURA\". IL VELO E' DELLE NOZZE. LO SPOSO NON C'E'.",
		"bruciato": "\"CAVALIER TEBALDO, L'INCENDIO DELL'ALA EST\". META' DELLA TELA E' NERA.", "ansaldo": "\"ANSALDO, BARONE DI MALORA\". TIENE UNA CLESSIDRA PER IL COLLO, COME SI TIENE UN'OCA."}
	if ha(main, "ch_biblioteca"):
		main.say(testi[n])
		return
	ritratti.append(n)
	var i := ritratti.size() - 1
	if n == "ansaldo" or ORDINE[i] != n:
		ritratti.clear()
		main.say(testi[n])
		main.snd("malora_stonato")
		if i > 0:
			coda.append(func(): main.say("DIETRO LE CORNICI QUALCOSA SI RICHIUDE"))
		return
	main.snd("malora_nota%d" % i)
	main.say(testi[n])
	if ritratti.size() == ORDINE.size():
		_ottieni("ch_biblioteca")
		main.snd("porta_chiave")
		_parla(CHIAVI["ch_biblioteca"][0], "LA TELA DI BRICIOLA SI SCOSTA DAL MURO. DIETRO, APPESA A UN CHIODO BASSO, ALL'ALTEZZA DI UNA BAMBINA: " + str(CHIAVI["ch_biblioteca"][1]))
		coda.append(main.save_game)


func _spinetta() -> void:
	if not ha(main, "spartito"):
		_parla("LA SPINETTA", "E' ACCORDATA. NEL LEGNO, SOTTO LA TASTIERA, C'E' UN CASSETTO SENZA MANIGLIA. SUL LEGGIO MANCA LO SPARTITO.")
		return
	var tw := create_tween()
	for i in [0, 1, 2, 1, 0, 2, 3]:
		tw.tween_callback(main.snd.bind("malora_nota%d" % i))
		tw.tween_interval(0.34)
	tw.tween_callback(func():
		coda.append(func():
			_ottieni("ch_cappella")
			_parla(CHIAVI["ch_cappella"][0], CHIAVI["ch_cappella"][1])
			_rumore(main.player.position)
			coda.append(main.save_game)))


func _orologio() -> void:
	_fatto("quadrante")
	if pezzi(main) < 3:
		var ho: Array = []
		for k in ["ore", "minuti", "carica"]:
			if ha(main, k):
				ho.append(str(CHIAVI[k][0]))
		_parla("L'OROLOGIO DELLA TORRE", "IL QUADRANTE E' NUDO: MANCANO LE DUE LANCETTE E LA CHIAVE DI CARICA. IL PENDOLO E' FERMO DI TRAVERSO, COME SE QUALCUNO LO TENESSE." + ("" if ho.is_empty() else " HAI: " + ", ".join(ho) + "."))
		return
	_fatto("carica")
	_parla("KILGORE", "CHIEDO SCUSA A TUTTI. E' ORA.")
	coda.append(func():
		rintocchi = 0.0
		_chiudi_torre(true)
		main.snd("rumble"))


func _barone() -> void:
	if _f("fine"):
		main.say("SULLA POLTRONA C'E' UNA VESTAGLIA ROSSA PIENA DI CENERE")
	elif not ha(main, "ch_ottavia"):
		_ottieni("ch_ottavia")
		_parla("IL BARONE", "PARLATE PIANO, SIETE IN ANTICIPO: LA TORTA E' A MEZZANOTTE. MIA FIGLIA DORME. POTETE GUARDARLA DALLA PORTA, ECCO LA CHIAVE. MA NON SVEGLIATELA. SE SI SVEGLIA MI CHIEDERA' CHE ORE SONO.")
		coda.append(main.save_game)
	elif ha(main, "carica"):
		_parla("IL BARONE", "QUELLA CHIAVE... DOVE L'AVETE... NO. NON DITEMELO. DITEMI SOLO SE AVEVA FREDDO.")
	else:
		_parla("IL BARONE", "UN MINUTO. TUTTI SI LAMENTANO, E IO HO CHIESTO SOLTANTO UN MINUTO.")


# ------------------------------------------------------------------ gli spaventi
func _entra(s: int) -> void:
	if s == 0 and not _f("bimba0") and _f("doc_governante"):
		_fatto("bimba0")
		_bimba("BimbaAtrio")
	if s == 2 and not _f("campanello"):      # i campanelli della servitu'
		_fatto("campanello")
		main.snd("malora_cordone")
		main.say("SUONA IL CAMPANELLO DELLA STANZA DI OTTAVIA")
	if s == 10 and not _f("dondolo"):
		_fatto("dondolo")
		main.snd("malora_cordone")
	_affaccia(s)
	if s == 8 and _f("cani") and not _f("bimba8"):
		_fatto("bimba8")
		_bimba("BimbaCorridoio")
	if s == TORRE and _f("carica") and not _f("fine") and rintocchi < 0.0 and _boss() == null:
		var c := Vector2i((main.player.position / 16.0).floor())      # un passo dentro, o la porta gli si chiude addosso
		main.player.position = main.cell_pos(main.free_near(c + Vector2i(2 if c.x < (carica()["stanze"][TORRE] as Rect2i).get_center().x else 0, 0)))
		_chiudi_torre(true)
		_nasce_boss()


func _eventi(_dt: float) -> void:
	if stanza == 8 and not _f("cani"):
		var c: Array = punti("cane")
		if not c.is_empty() and main.player.position.x > (c[0]["pos"] as Vector2).x - 30.0:
			_fatto("cani")
			for i in c.size():
				get_tree().create_timer(0.05 + i * 0.75, false).timeout.connect(_cane.bind(c[i]["pos"]))
	if bimba != null and is_instance_valid(bimba) and bimba.visible:
		bimba_t += _dt
		var bp := Vector2(bimba.position.x, bimba.position.z) * 16.0
		if main.player.position.distance_to(bp) < 46.0 or bimba_t > 6.0:      # si avvicina e non c'e' piu'
			bimba.visible = false
			main.burst(bp, Color(0.7, 0.8, 1.0), 14, 22.0, 0.9)


func _cane(p: Vector2) -> void:
	if not is_inside_tree() or main.area != AREA:
		return
	main.snd("malora_vetro")
	main.shake(5.0)
	main.burst(p, Color(0.6, 0.78, 1.0), 34, 95.0, 0.7)
	var e: Enemy = main.spawn_enemy("wolf", main.cell_pos(main.free_near(Vector2i((p / 16.0).floor()) + Vector2i(0, 1))), 1.5)
	e.awake = true
	e.set_meta("caccia", true)


func _bimba(nome: String) -> void:
	var p := punto(nome)
	if p.is_empty() or vista == null:
		return
	bimba_t = 0.0
	bimba = cose[nome]
	bimba.visible = true
	main.snd("evento_eco")


## la cena: finche' nessuno tocca la torta stanno seduti
func _si_alzano() -> void:
	_fatto("festa")
	main.shake(4.0)
	main.snd("roar")
	for p: Dictionary in punti("invitato"):
		if cose.has(p["nome"]):
			(cose[p["nome"]] as Node3D).visible = false
		var e: Enemy = main.spawn_enemy("zombie", p["pos"], 1.5)
		e.awake = true
		e.stun = randf_range(0.5, 1.6)
	main.say("LA FESTA E' COMINCIATA")


func _candele_spente() -> void:
	buio_t = 11.0
	main.snd("time_suck")
	_parla("UNA VOCE DI BAMBINA", "SPEGNI LA LUCE, COSI' NON CI VEDONO.")
	var r: Rect2i = carica()["stanze"][10]
	coda.append(func():
		for q in [Vector2i(1, 7), Vector2i(9, 7)]:
			var e: Enemy = main.spawn_enemy("ghoul_pale", main.cell_pos(main.free_near(r.position + q)), 1.5)
			e.awake = true)


# ------------------------------------------------------------------ chi cade si rialza
func _a_terra(e: Enemy) -> void:
	if e.kind in ["rat", "spider", "wolf"] or not (main.skin is W3DSkin):
		return
	var sk: W3DSkin = main.skin
	var sc := veste(e)
	if sc == "":
		sc = Disegni.scena_nemico(e.kind)
	if sc == "":
		return
	var h := Node3D.new()
	h.add_child(sk.disegno_figura(sc))
	vista.add_child(h)
	h.scale = Vector3.ONE * e.scl * W3DSkin.DISEGNO_SCALA
	h.position = Vector3(e.position.x / 16.0, 0.0, e.position.y / 16.0)
	h.rotation = Vector3(-PI * 0.5, randf() * TAU, 0.0)
	caduti.append({"k": e.kind, "pos": e.position, "mult": e.zmult, "t": RIALZO, "nodo": h})
	if not _f("rialzo"):
		_fatto("rialzo")
		coda.append(func(): _parla("KILGORE", "RESPIRA ANCORA. NON E' MORTO: QUI DENTRO NESSUNO CI RIESCE. FRA POCO SI RIALZERA'."))


func _rialzi(dt: float) -> void:
	for i in range(caduti.size() - 1, -1, -1):
		var c: Dictionary = caduti[i]
		c["t"] = float(c["t"]) - dt
		var h: Node3D = c["nodo"]
		if float(c["t"]) < 2.0 and is_instance_valid(h):      # prima si muove, poi si alza
			h.rotation.z = sin(clock * 22.0) * 0.07
		if float(c["t"]) > 0.0:
			continue
		if is_instance_valid(h):
			h.queue_free()
		caduti.remove_at(i)
		var e: Enemy = main.spawn_enemy(str(c["k"]), c["pos"], float(c["mult"]))
		e.xp = 0
		e.stun = 0.8
		main.burst(c["pos"], Color(0.5, 0.55, 0.8), 14, 35.0, 0.6)


## i nemici delle altre stanze non sentono attraverso i muri
func _addormenta(dt: float) -> void:
	_controlla -= dt
	if _controlla > 0.0:
		return
	_controlla = 0.25
	for e in main.enemies:
		if not is_instance_valid(e) or e == fedele or e.is_boss or e.has_meta("caccia"):
			continue
		if e.awake and e.t - e.last_hit_t > 4.0 and _stanza_di(e.position) != stanza and not Stealth._clear(main, e.position, main.player.position):
			e.awake = false


# ------------------------------------------------------------------ gli armadi
func _nasconditi(p: Dictionary) -> void:
	nascosto = p.duplicate()
	nascosto["da"] = main.player.position
	nascosto["visto"] = is_instance_valid(fedele) and fedele.visible and f_stato == "caccia" and fedele.position.distance_to(main.player.position) < VISTA and Stealth._clear(main, fedele.position, main.player.position)
	main.snd("porta_chiude")
	main.player.set_process(false)
	main.player.spr.visible = false
	buio_t = 0.0


func _dentro_armadio() -> void:
	main.player.position = nascosto["da"]
	main.player.inv = 0.4
	main.player.spr.visible = false


func _esci_armadio(preso := false) -> void:
	main.player.set_process(true)
	main.player.spr.visible = true
	main.snd("porta_apre")
	nascosto = {}
	if preso:
		main.player.inv = 0.0


# ------------------------------------------------------------------ FEDELE
func _arriva_fedele() -> void:
	_fatto("fedele")
	var c := punto("biblioteca")
	fedele = _nasce(c["pos"] + Vector2(-26, 0))
	f_stato = "caccia"
	f_perso = 0.0
	main.snd("malora_cordone")
	_parla("FEDELE, IL MAGGIORDOMO", "IL SIGNORE NON RICEVE A QUEST'ORA. E QUESTA, SIGNORE, E' SEMPRE QUEST'ORA. LA PREGO DI RESTITUIRE LA CHIAVE.")
	coda.append(func(): main.say("NON SI PUO' UCCIDERE: SCAPPA, NASCONDITI IN UN ARMADIO O ATTIRALO CON UN CORDONE"))
	coda.append(main.save_game)


func _nasce(p: Vector2) -> Enemy:
	var e: Enemy = main.spawn_enemy(SERVO, main.cell_pos(main.free_near(Vector2i((p / 16.0).floor()))), 1.5)
	e.set_meta("ora_ferma", true)
	e.set_meta("sorvegliante", true)
	e.set_meta("caccia", true)
	e.set_meta("malora", true)
	e.awake = true
	return e


func _giu(e: Enemy) -> void:
	if f_stato == "giu":
		return
	f_stato = "giu"
	f_t = GINOCCHIO
	e.visible = false
	main.enemies.erase(e)      # a terra non lo si colpisce
	main.snd("slam")
	main.shake(5.0)
	main.say("FEDELE CADE. SI RIALZERA'")
	main.drop(e.position, "soul", 40)
	_steso(e.position, e.scl)


## il corpo del maggiordomo a terra
func _steso(p: Vector2, scala: float) -> void:
	if f_corpo == null and main.skin is W3DSkin:
		f_corpo = Node3D.new()
		f_corpo.add_child((main.skin as W3DSkin).disegno_figura("maggiordomo"))
		vista.add_child(f_corpo)
		f_corpo.scale = Vector3.ONE * scala * W3DSkin.DISEGNO_SCALA
	if f_corpo == null:
		return
	f_corpo.position = Vector3(p.x / 16.0, 0.0, p.y / 16.0)
	f_corpo.rotation = Vector3(-PI * 0.5, randf() * TAU, 0.0)
	f_corpo.visible = true


func _rumore(p: Vector2) -> void:
	if not is_instance_valid(fedele) or f_stato in ["giu", "caccia"]:
		return
	if piano(p) == 2:
		return
	if piano(fedele.position) != piano(p):
		f_segue = 4.0
		f_scala = punto("Pianerottolo" if piano(p) == 1 else "Scalone")["pos"]
	f_stato = "rumore"
	f_meta = p
	f_via_t = 0.0


func _maggiordomo(dt: float) -> void:
	if _f("carica"):
		_boss_passo(dt)
		return
	if not _f("fedele"):
		return
	if not is_instance_valid(fedele) or fedele.is_queued_for_deletion():      # dopo un riposo o una morte: ricomincia lontano
		caduti.map(func(c): if is_instance_valid(c["nodo"]): c["nodo"].queue_free())
		caduti.clear()
		if f_corpo != null:
			f_corpo.visible = false
		f_stato = "ronda"
		fedele = _nasce(_ronda_lontana())
	var e := fedele
	e.stun = 0.0
	e.touch_cd = 1.0
	e.kb *= 0.6
	f_cd -= dt
	var pl: Vector2 = main.player.position
	if f_segue > 0.0:
		f_segue -= dt
		if f_segue <= 0.0 and f_stato != "giu":
			e.position = main.cell_pos(main.free_near(Vector2i((f_scala / 16.0).floor())))
			main.snd("porta_apre")
			f_via_t = 0.0
			if f_stato == "caccia":
				f_perso = 0.0
				f_stato = "cerca"
				f_t = 6.0
				f_meta = pl
	if f_stato == "giu":
		f_t -= dt
		if f_t <= 0.0:
			e.visible = true
			main.enemies.append(e)
			f_corpo.visible = false
			f_stato = "cerca"
			f_meta = pl
			f_t = 5.0
		return
	var stesso := piano(e.position) == piano(pl)
	var d := e.position.distance_to(pl)
	var vede := stesso and not ciechi and nascosto.is_empty() and stanza != SICURA and d < VISTA and (d < 40.0 or absf(angle_difference((e.get_meta("guarda", Vector2.DOWN) as Vector2).angle(), (pl - e.position).angle())) < 1.15 or f_stato == "caccia") and Stealth._clear(main, e.position, pl)
	if e.tel > 0.0:      # il fendente: si vede partire
		e.tel -= dt
		if e.tel <= 0.0 and d < 26.0 and nascosto.is_empty():
			main.player.hurt(main.player.max_hp * 0.34, (pl - e.position).normalized())
		return
	if vede:
		if f_stato != "caccia":
			main.snd("malora_cordone")
			main.popup(e.position + Vector2(0, -30), "SIGNORE.", Color(0.95, 0.85, 0.7))
		f_stato = "caccia"
		f_perso = 0.0
		f_meta = pl
	match f_stato:
		"caccia":
			f_perso += dt
			if f_perso < 0.9:
				f_meta = pl
			if bool(nascosto.get("visto", false)):      # ti ha visto entrare: apre l'armadio
				f_meta = nascosto["da"]
				if d < 24.0:
					_esci_armadio(true)
					e.tel = 0.35
					main.snd("roar")
					return
			elif f_perso > 4.5 or (f_perso > 0.9 and e.position.distance_to(f_meta) < 14.0):
				f_stato = "cerca"
				f_t = 6.0
			_cammina(e, f_meta, PASSO_CACCIA, dt)
			if d < 20.0 and f_cd <= 0.0 and nascosto.is_empty():
				e.tel = 0.5
				f_cd = 1.5
				main.snd("swing")
		"rumore":
			if _cammina(e, f_meta, PASSO_RUMORE, dt):
				f_stato = "cerca"
				f_t = 5.0
		"cerca":      # gira nella stanza dove ti ha perso, guardandosi attorno
			f_t -= dt
			if e.position.distance_to(f_meta) > 14.0 and f_t > 0.0:
				_cammina(e, f_meta, PASSO, dt)
			else:
				e.set_meta("guarda", Vector2.from_angle(clock * 1.7))
			if f_t <= -2.0:
				f_stato = "ronda"
				f_i = _prossima()
		_:
			var rr: Array = punti("ronda")
			f_i = clampi(f_i, 0, rr.size() - 1)
			if piano(rr[f_i]["pos"]) != piano(e.position):
				f_i = _prossima()
			if _cammina(e, rr[f_i]["pos"], PASSO, dt):
				f_t -= dt
				e.set_meta("guarda", Vector2.from_angle(clock * 1.3))
				if f_t <= 0.0:
					f_t = 2.5
					f_i = _prossima()
			f_lontano = 0.0 if stesso or piano(pl) == 2 else f_lontano + dt
			if f_lontano > 22.0:      # se si sta a lungo su un altro piano, prima o poi ci passa
				f_lontano = 0.0
				e.position = main.cell_pos(main.free_near(Vector2i((_ronda_lontana() / 16.0).floor())))
				f_via_t = 0.0
	_passi(dt, d if stesso else 9999.0)


func _passi(dt: float, d: float) -> void:
	_tic -= dt
	if d > 260.0 or _tic > 0.0:
		return
	_tic = 0.5 if f_stato == "caccia" else 0.85
	if main.sfx_node != null:
		main.sfx_node.play("malora_tic", -2.0 - d * 0.085)
		if f_stato != "cerca":
			main.sfx_node.play("malora_passo", 1.0 - d * 0.08)


func _ronda_lontana() -> Vector2:
	var best := Vector2.ZERO
	var bd := -1.0
	var pn := mini(piano(main.player.position), 1)
	for p: Dictionary in punti("ronda"):
		if piano(p["pos"]) != pn or _stanza_di(p["pos"]) == stanza:
			continue
		var d: float = (p["pos"] as Vector2).distance_to(main.player.position)
		if d > bd:
			bd = d
			best = p["pos"]
	return best


## il prossimo punto del giro, sullo stesso piano e raggiungibile
func _prossima() -> int:
	var rr: Array = punti("ronda")
	for k in range(1, rr.size() + 1):
		var i := (f_i + k) % rr.size()
		if piano(rr[i]["pos"]) == piano(fedele.position) and not _via(fedele.position, rr[i]["pos"]).is_empty():
			return i
	return f_i


func _via(a: Vector2, b: Vector2) -> PackedVector2Array:
	var ca := _libera(Vector2i((a / 16.0).floor()))
	var cb := _libera(Vector2i((b / 16.0).floor()))
	if ca.x < 0 or cb.x < 0:
		return PackedVector2Array()
	return astar.get_point_path(ca, cb)


func _libera(c: Vector2i) -> Vector2i:
	for r in 3:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var q := c + Vector2i(dx, dy)
				if astar.is_in_boundsv(q) and not astar.is_point_solid(q):
					return q
	return Vector2i(-1, -1)


## un passo verso la meta, aprendo le porte che incontra; vero se e' arrivato (o se non c'e' strada)
func _cammina(e: Enemy, meta: Vector2, vel: float, dt: float) -> bool:
	if e.position.distance_to(meta) < 12.0:
		return true
	f_via_t -= dt
	if f_via_t <= 0.0 or f_via.is_empty():
		f_via_t = 0.35
		f_via = _via(e.position, meta)
		if f_via.is_empty():
			return true
	while f_via.size() > 1 and e.position.distance_to(f_via[0]) < 11.0:
		f_via.remove_at(0)
	var u := (f_via[0] - e.position).normalized()
	for p: Dictionary in punti("porta"):
		if not _aperta(p) and (p["pos"] as Vector2).distance_to(e.position) < 26.0 and _serve_chiave(p) == "" and p["nome"] != "stanza_governante":
			apri_porta(p, "fedele")
	var prima := e.position
	main.move_body(e, u * vel * dt, 4.0)
	if e.position.distance_to(prima) < vel * dt * 0.2:      # uno spigolo: lo si passa di lato
		main.move_body(e, u.orthogonal() * vel * dt * (1.0 if fmod(clock, 2.0) < 1.0 else -1.0), 4.0)
	e.set_meta("guarda", u)
	return false


# ------------------------------------------------------------------ mezzanotte
func _boss() -> Enemy:
	for e in main.enemies:
		if is_instance_valid(e) and e.kind == BOSS and not e.dying:
			return e
	return null


func _rintocca(dt: float) -> void:
	if rintocchi < 0.0:
		return
	var prima := int(rintocchi)
	rintocchi += dt / 0.62
	var n := int(rintocchi)
	if n != prima and n <= 12:
		main.snd("gigowatt_rintocco")
		main.shake(3.0 + n * 0.3)
		for e in main.enemies.duplicate():      # a ogni colpo qualcuno, finalmente, cade
			if is_instance_valid(e) and e.kind != BOSS and randf() < 0.35 + n * 0.06:
				main.burst(e.position, Color(0.75, 0.8, 0.95), 20, 40.0, 1.0)
				main.enemies.erase(e)
				e.queue_free()
		for c in caduti:
			if is_instance_valid(c["nodo"]):
				c["nodo"].queue_free()
		caduti.clear()
		fedele = null
		if f_corpo != null:
			f_corpo.visible = false
	if n > 12:
		rintocchi = -1.0
		_nasce_boss()
		_parla("FEDELE, IL MAGGIORDOMO", "DODICI. LO SENTE, SIGNORE? E' LA PRIMA VOLTA CHE HO MALE ALLE GINOCCHIA DA NON SO QUANTI ANNI. IL SIGNOR BARONE NON DEVE SAPERLO. MI PERMETTA DI ACCOMPAGNARLA ALLA PORTA.")


func _nasce_boss() -> void:
	var r: Rect2i = carica()["stanze"][TORRE]
	var e: Enemy = main.spawn_enemy(BOSS, main.cell_pos(main.free_near(Vector2i(r.position.x + 2, r.position.y + 9))), 1.0)
	e.set_meta("caccia", true)
	e.set_meta("malora", true)
	e.awake = true
	b_t = 1.6
	b_mossa = ""
	b_fase = 0
	main.snd("roar")


func _boss_passo(dt: float) -> void:
	var e := _boss()
	if e == null:
		return
	e.touch_cd = 1.0
	e.stun = 0.0
	var pl: Vector2 = main.player.position
	var to := pl - e.position
	var d := to.length()
	var u := to / maxf(d, 0.001)
	var fz := 0 if e.hp > e.max_hp * 0.66 else (1 if e.hp > e.max_hp * 0.33 else 2)
	if fz > b_fase:
		b_fase = fz
		main.snd("gigowatt_rintocco")
		main.shake(8.0)
		main.popup(e.position + Vector2(0, -30), ["", "INSISTO, SIGNORE.", "BASTA."][fz], Color(1.0, 0.8, 0.6))
		if fz == 2:
			buio_t = 5.0
	b_t -= dt
	match b_mossa:
		"":
			e.set_meta("guarda", u)
			if d > 20.0:
				_cammina(e, pl, 54.0 + 9.0 * b_fase, dt)
			if b_t <= 0.0:
				b_n = 0
				if d < 44.0:
					b_mossa = "fendente"
				else:
					var mazzo: Array = (["posate", "scatto", "rintocchi"] if b_fase > 0 else ["posate", "scatto"]).filter(func(x): return x != b_ultima)      # mai due volte la stessa di fila
					b_mossa = mazzo.pick_random()
					b_ultima = b_mossa
				b_t = {"fendente": 0.45, "posate": 0.55, "scatto": 0.65, "rintocchi": 0.3}[b_mossa]
				e.tel = b_t
				b_dir = u
				if b_mossa == "scatto":
					main.snd("cock")
		"fendente":      # due o tre colpi in avanzata: si schiva di lato, poi e' scoperto
			e.tel = maxf(b_t, 0.01) if b_t > 0.0 else 0.0
			if b_t <= 0.0:
				main.snd("swing")
				main.move_body(e, u * 13.0, 4.0)
				if d < 34.0:
					main.player.hurt(e.dmg, u)
				b_n += 1
				b_t = 0.38
				if b_n >= 2 + mini(b_fase, 1):
					_scoperto(e, 1.1)
		"posate":
			e.set_meta("guarda", u)
			if b_t <= 0.0:
				var n := 5 + 2 * b_fase
				for i in n:
					main.spawn_projectile(e.position + Vector2(0, -6), u.rotated((i - (n - 1) * 0.5) * 0.2 + (0.1 if b_n % 2 == 1 else 0.0)), 125.0, e.dmg * 0.7, 0.0, "knife")
				main.snd("swing")
				b_n += 1
				b_t = 0.5
				if b_n >= 1 + b_fase:
					_scoperto(e, 0.9)
		"scatto":      # la mira si ferma un attimo prima di partire
			if b_t > 0.2:
				b_dir = u
				e.set_meta("guarda", u)
			if b_t <= 0.0:
				if b_n == 0:
					b_n = 1
					f_colpo = false
					main.snd("roll")
				e.lunge = 0.1
				main.move_body(e, b_dir * 235.0 * dt, 4.0)
				if d < 20.0 and not f_colpo:
					f_colpo = true
					main.player.hurt(e.dmg * 1.15, b_dir)
				if b_t < -0.5:
					e.lunge = 0.0
					_scoperto(e, 1.2)
		"rintocchi":      # i cerchi battono dove sei: bisogna continuare a muoversi
			if b_t <= 0.0:
				main.snd("gigowatt_rintocco")
				main.spawn_hazard(pl, 30.0, 0.75, 0.2, e.dmg * 0.9, 0.0, Color(0.6, 0.75, 1.0))
				b_n += 1
				b_t = 0.55
				if b_n >= 4 + b_fase * 2:
					_scoperto(e, 1.0)
		"scoperto":
			if b_t <= 0.0:
				b_mossa = ""
				b_t = randf_range(0.7, 1.2) - 0.15 * b_fase


func _scoperto(e: Enemy, t: float) -> void:
	b_mossa = "scoperto"
	b_t = t
	e.tel = 0.0
	e.recover_t = t


func _vinto(p: Vector2) -> void:
	_fatto("fine")
	_chiudi_torre(false)
	for q: Dictionary in punti("porta"):
		if not _aperta(q):
			apri_porta(q, "ora")
	_vuota.call_deferred(main)
	_steso(p, float(Enemy.DEFS[BOSS][7]))
	buio_t = 0.0
	var qui: Vector2 = main.cell_pos(main.free_near(Vector2i((main.player.position / 16.0).floor()) + Vector2i(2, -3)))      # davanti a Kilgore, sopra la finestra del dialogo
	var h: Node3D = cose["BimbaCripta"]
	h.position = Vector3(qui.x / 16.0, 0.0, qui.y / 16.0)
	h.rotation.y = atan2(-(p - qui).x, -(p - qui).y)
	bimba = h
	coda.append(func():
		_bimba("BimbaCripta")
		bimba.position = Vector3(qui.x / 16.0, 0.0, qui.y / 16.0)
		bimba_t = -4.0
		_parla("FEDELE, IL MAGGIORDOMO", "SIGNORINA... E' ALZATA. A QUEST'ORA. AVREI DOVUTO DIRGLIELO SUBITO."))
	coda.append(func(): _parla("OTTAVIA", "NON FA NIENTE, FEDELE. ADESSO E' DOMANI."))
	coda.append(func(): _parla("OTTAVIA", "QUESTO TIENILO TU: E' IL MINUTO CHE MANCAVA. PAPA' L'HA STRETTO TROPPO FORTE. TU SAPRAI QUANDO LASCIARLO ANDARE."))
	coda.append(func(): MinutoOttavia.dai(main))
	coda.append(func():
		for i in 8:
			main.drop(p + Vector2(randf_range(-24, 24), randf_range(-14, 14)), "soul", 120)
		main.say("CASTEL MALORA: L'ORA E' PASSATA")
		main.save_game())


# ------------------------------------------------------------------ cio' che si vede
func _vista(dt: float) -> void:
	var sk: W3DSkin = main.skin
	for p: Dictionary in punti("porta"):
		var q: Dictionary = porte[p["nome"]]
		q["apri"] = move_toward(float(q["apri"]), 1.0 if _aperta(p) else 0.0, dt * 2.2)
		var a := smoothstep(0.0, 1.0, float(q["apri"])) * 1.75
		(q["ante"][0] as Node3D).rotation.y = -a
		(q["ante"][1] as Node3D).rotation.y = a
	var ss: Array = carica()["stanze"]
	var pc: Vector2 = main.player.position / 16.0
	for i in ss.size():
		var vicina: bool = i == stanza or Rect2(ss[i]).grow(1.6).has_point(pc)
		var pari: bool = piano((ss[i] as Rect2i).get_center() * 16.0) == piano(main.player.position)      # gli altri piani non si vedono
		var meta := 0.0 if vicina else (0.7 if pari and (stato(main)["viste"] as Dictionary).has(str(i)) else 1.0)
		if _f("fine") and meta < 1.0:
			meta *= 0.5
		var v: Array = veli[i]
		v[1] = move_toward(float(v[1]), meta, dt * 2.6)
		(v[0] as MeshInstance3D).visible = float(v[1]) > 0.01
		((v[0] as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("forza", v[1])
	for k: String in cose:
		var n: Node3D = cose[k]
		if n.has_meta("figura"):
			n.position.y = sk._disegno_y(n.position.x, n.position.z)
		elif n.has_meta("gira"):
			n.rotation.y += dt * 0.9
	for c: Dictionary in caduti:
		if is_instance_valid(c["nodo"]):
			var h: Node3D = c["nodo"]
			h.position.y = sk._disegno_y(h.position.x, h.position.z) + 0.14
	if f_corpo != null and f_corpo.visible:
		f_corpo.position.y = sk._disegno_y(f_corpo.position.x, f_corpo.position.z) + 0.14
	# la lanterna di Fedele: si vede arrivare la luce prima di lui
	var chi: Enemy = _boss() if _f("carica") else (fedele if is_instance_valid(fedele) and fedele.visible else null)
	f_luce.visible = chi != null
	if chi != null:
		f_luce.position = Vector3(chi.position.x / 16.0, 1.5, chi.position.y / 16.0)
		f_luce.light_energy = 2.6 + 0.3 * sin(clock * 9.0)
	_vivi(dt)
	(mani["ore"] as Node3D).visible = _f("carica") or ha(main, "ore") and _f("quadrante") and stanza == TORRE
	(mani["minuti"] as Node3D).visible = _f("carica") or ha(main, "minuti") and _f("quadrante") and stanza == TORRE
	var arrivo := 0.0 if _f("carica") else -0.52
	(mani["minuti"] as Node3D).rotation.y = move_toward((mani["minuti"] as Node3D).rotation.y, -arrivo * 0.2, dt)
	_velo(dt)


## le cose che si muovono quando non le si guarda
func _vivi(dt: float) -> void:
	var eroe: Vector2 = main.player.position / 16.0
	var verso: Vector2 = main.player.face
	var ferme := _f("fine")
	for q: Dictionary in vivi:
		var n: Node3D = q["n"]
		var p := Vector2(n.position.x, n.position.z)
		var d := eroe - p
		match str(q["moto"]):
			"guarda":      # si gira solo quando Kilgore le da' le spalle, tutta in una volta
				if not ferme and d.length() < 9.0 and verso.dot(d.normalized()) > 0.25:
					n.rotation.y = lerp_angle(n.rotation.y, atan2(d.x, d.y), 1.0 - exp(-dt * 14.0))
			"dondola":     # va da solo; se ci si avvicina si ferma di colpo
				var va := 0.0 if ferme or d.length() < 2.3 or stanza != int(q["stanza"]) else 1.0
				q["forza"] = move_toward(float(q["forza"]), va, dt * (0.35 if va > 0.0 else 5.0))
				n.rotation.z = sin(clock * 2.6) * 0.15 * float(q["forza"])
			"vaga":
				if stanza == int(q["stanza"]):
					q["vista"] = true
				elif bool(q["vista"]) and not ferme:      # uscito dalla stanza: al ritorno e' da un'altra parte
					q["vista"] = false
					q["i"] = (int(q["i"]) + 1) % (q["posti"] as Array).size()
					var np: Vector2 = q["posti"][q["i"]]
					n.position = Vector3(np.x, n.position.y, np.y)
					n.rotation.y = randf() * TAU
	for l: Array in luna:      # chi e' affacciato se ne va appena ci si avvicina alla sua ombra
		var m: ShaderMaterial = l[0]
		var s: float = m.get_shader_parameter("sagoma")
		if s > 0.0 and (eroe.distance_to(l[2]) < 3.2 or bool(l[3])):
			if not bool(l[3]):
				l[3] = true
				main.snd("evento_eco")
			m.set_shader_parameter("sagoma", move_toward(s, 0.0, dt * 3.5))


## ogni volta che si entra in una stanza con le finestre, davanti a un vetro puo' esserci qualcuno
func _affaccia(s: int) -> void:
	var qui := luna.filter(func(l): return int(l[1]) == s)
	for l: Array in qui:
		(l[0] as ShaderMaterial).set_shader_parameter("sagoma", 0.0)
	if qui.is_empty() or _f("fine") or (s != 8 and randf() < 0.45):
		return
	var eroe: Vector2 = main.player.position / 16.0
	qui = qui.filter(func(l): return eroe.distance_to(l[2]) > 4.0)
	if qui.is_empty():
		return
	var l: Array = qui.pick_random()
	l[3] = false
	(l[0] as ShaderMaterial).set_shader_parameter("chi", 0 if randf() < 0.65 else 1)
	(l[0] as ShaderMaterial).set_shader_parameter("sagoma", 1.0)


func _luce_a_terra(p: Array, st: int, tipo: int, col: Color, forza: float) -> void:
	var am := SurfaceTool.new()
	am.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 6      # a fasce: il pavimento si piega col resto del mondo
	for i in n:
		var a := float(i) / n
		var b := float(i + 1) / n
		var q := [[0.0, a], [1.0, a], [1.0, b], [0.0, b]]
		for j in [0, 1, 2, 0, 2, 3]:
			var u: float = q[j][0]
			var v: float = q[j][1]
			var w: Vector2 = (p[0] as Vector2).lerp(p[1], u).lerp((p[3] as Vector2).lerp(p[2], u), v)
			am.set_uv(Vector2(u, 1.0 - v))
			am.add_vertex(Vector3(w.x, 0.13, w.y))
	var mi := MeshInstance3D.new()
	mi.mesh = am.commit()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/castello_finestra.gdshader")
	sm.set_shader_parameter("tipo", tipo)
	sm.set_shader_parameter("colore", col)
	sm.set_shader_parameter("forza", forza)
	sm.set_shader_parameter("sagoma", 0.0)
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vista.add_child(mi)
	if tipo == 0:
		luna.append([sm, st, ((p[0] as Vector2) + (p[2] as Vector2)) * 0.5, false])


## finestre, rosone, bambole e il resto che non sta fermo
func _costruisci_vivi(sk: W3DSkin) -> void:
	var ss: Array = carica()["stanze"]
	for f: Vector2i in main.area_look.get("vetrate", []):
		if f.x == 6:      # la cappella ha il rosone
			continue
		var o := Vector2(ss[f.x].position) + Vector2(f.y + 0.5, 0.15)
		var l := minf(4.4, ss[f.x].size.y - 0.4)
		_luce_a_terra([o + Vector2(-0.62, 0), o + Vector2(0.62, 0), o + Vector2(1.75, l), o + Vector2(-0.35, l)], f.x, 0, Color(0.36, 0.5, 0.9), 0.55)
	for p: Dictionary in punti("rosone"):
		var c: Vector2 = p["pos"] / 16.0
		_luce_a_terra([c + Vector2(-2.7, -2.7), c + Vector2(2.7, -2.7), c + Vector2(2.7, 2.7), c + Vector2(-2.7, 2.7)], 6, 1, Color.WHITE, 0.26)
	var r := RandomNumberGenerator.new()
	for p: Dictionary in punti("vivo"):
		var tipo := str(p["tipo"])
		OggettiScene.assicura(tipo)
		var b := W3DBuilder.new()
		r.seed = hash(str(p["nome"]))
		if not OggettiScene.metti(b, tipo, Transform3D.IDENTITY, Vector2.ZERO, r, [], [], false):
			continue
		var n := _mesh(b, sk)
		var q: Vector2 = p["pos"] / 16.0
		n.position = Vector3(q.x, float(p.get("alto", 0.0)), q.y)
		n.rotation.y = r.randf_range(-0.5, 0.5) if tipo != "bambola" else PI + r.randf_range(-0.3, 0.3)
		vista.add_child(n)
		var posti: Array = [q]
		for e: Dictionary in punti("posto"):
			if e["di"] == p["nome"]:
				posti.append(e["pos"] / 16.0)
		vivi.append({"n": n, "moto": p["moto"], "stanza": _stanza_di(p["pos"]), "forza": 0.0, "vista": false, "i": 0, "posti": posti})


func _velo(dt: float) -> void:
	var f: float = _mat.get_shader_parameter("forza")
	f = move_toward(f, 1.0 if buio_t > 0.0 or not nascosto.is_empty() else 0.0, dt * 3.0)
	_mat.set_shader_parameter("forza", f)
	_rect.visible = f > 0.01 and main.state in ["play", "dialog", "fade"]
	if not _rect.visible:
		return
	var vp: Vector2 = main.get_viewport().get_visible_rect().size
	_mat.set_shader_parameter("aspetto", vp.x / vp.y)
	_mat.set_shader_parameter("eroe", Vector2(0.5, 0.5))
	_mat.set_shader_parameter("raggio", 0.34 if nascosto.is_empty() else 0.4)


func _b() -> W3DBuilder:
	var b := W3DBuilder.new()
	b.mat = W3DBuilder.M_WOOD
	b.sat = 1.08
	b.con = 1.05
	return b


func _mesh(b: W3DBuilder, sk: W3DSkin) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = b.mesh()
	mi.material_override = sk.mat
	return mi


func _figura(sk: W3DSkin, scena: String, p: Dictionary, vis: bool, verso := Vector2.DOWN) -> Node3D:
	var h := Node3D.new()
	h.add_child(sk.disegno_figura(scena))
	h.scale = Vector3.ONE * W3DSkin.DISEGNO_SCALA
	h.position = Vector3(p["pos"].x / 16.0, 0.0, p["pos"].y / 16.0)
	h.rotation.y = atan2(-verso.x, -verso.y)
	h.set_meta("figura", true)
	h.visible = vis
	vista.add_child(h)
	cose[p["nome"]] = h
	return h


func _costruisci_vista(sk: W3DSkin) -> void:
	vista = Node3D.new()
	vista.name = "CastelMalora"
	sk.vp.add_child(vista)
	for f: Array in main.flick:      # i lumi a gas ai muri: il motore disegna le torce delle aree ma non le accende
		var l: Variant = f[0]
		if is_instance_valid(l) and (l as Node).get_parent().has_meta("torcia"):
			var tc: Vector2i = (l as Node).get_parent().get_meta("torcia")
			sk._luce_propria(Vector3(tc.x + 0.5, 1.9, tc.y + 1.9), 1.35, Color(1.0, 0.7, 0.36))
	var legno := Color(0.14, 0.075, 0.06)
	var oro := Color(0.5, 0.36, 0.13)
	for p: Dictionary in punti("porta"):
		var g := Node3D.new()
		g.position = Vector3(p["pos"].x / 16.0, 0.0, p["pos"].y / 16.0)
		g.rotation.y = float(p["yaw"])
		vista.add_child(g)
		var ante: Array = []
		var grata: bool = p["nome"] == "cripta"
		for s in [1.0, -1.0]:
			var perno := Node3D.new()
			perno.position = Vector3(-s, 0, 0)
			var b := _b()
			if grata:
				b.mat = 0
				for i in 6:
					b.box(Transform3D(Basis.IDENTITY, Vector3(s * (0.1 + i * 0.16), 1.2, 0)), Vector3(0.05, 2.4, 0.05), Color(0.17, 0.16, 0.17), 0.05)
				for y in [0.3, 1.3, 2.3]:
					b.box(Transform3D(Basis.IDENTITY, Vector3(s * 0.5, y, 0)), Vector3(0.96, 0.08, 0.08), Color(0.2, 0.18, 0.18), 0.05)
			else:
				b.box(Transform3D(Basis.IDENTITY, Vector3(s * 0.5, 1.25, 0)), Vector3(0.98, 2.5, 0.16), legno, 0.06)
				for f in [-1.0, 1.0]:
					b.lastra(Transform3D(Basis.IDENTITY, Vector3(s * 0.5, 0.25, f * 0.09)), CastelloStile.arco(0.76, 2.0), 0.05, legno * 1.7)
					b.lastra(Transform3D(Basis.IDENTITY, Vector3(s * 0.5, 0.33, f * 0.11)), CastelloStile.arco(0.56, 1.74), 0.05, legno * 0.55)
				b.box(Transform3D(Basis.IDENTITY, Vector3(s * 0.5, 2.52, 0)), Vector3(1.0, 0.07, 0.26), legno * 2.0, 0.04)
				for q in 3:
					b.shard(Vector3(s * (0.2 + q * 0.3), 2.54, 0), Vector3(s * (0.2 + q * 0.3), 2.86, 0), 0.05, 0.05, oro, 0.3, 0.0, 0.0)
			b.mat = 0
			for f in [-1.0, 1.0]:
				b.palla(Vector3(s * 0.88, 1.15, f * 0.14), Vector3(0.06, 0.06, 0.06), oro, 7, 5)
			if str(p.get("chiave", "")) != "":      # la serratura grande dice che serve una chiave
				b.box(Transform3D(Basis.IDENTITY, Vector3(s * 0.84, 1.35, 0)), Vector3(0.26, 0.42, 0.26), oro, 0.04)
			perno.add_child(_mesh(b, sk))
			g.add_child(perno)
			ante.append(perno)
		porte[p["nome"]] = {"ante": ante, "apri": 1.0 if _aperta(p) else 0.0}
	for r: Rect2i in carica()["stanze"]:
		var vb := W3DBuilder.new()
		var x0 := r.position.x - 0.92
		var z0 := r.position.y - 0.92
		for iz in ceili((r.size.y + 1.84) / 2.0):
			for ix in ceili((r.size.x + 1.84) / 2.0):
				var a := Vector2(x0 + ix * 2.0, z0 + iz * 2.0)
				var c := Vector2(minf(a.x + 2.0, r.end.x + 0.92), minf(a.y + 2.0, r.end.y + 0.92))
				vb.quad(Vector3(a.x, 3.35, a.y), Vector3(c.x, 3.35, a.y), Vector3(c.x, 3.35, c.y), Vector3(a.x, 3.35, c.y), Color.BLACK)
		var mi := MeshInstance3D.new()
		mi.mesh = vb.mesh()
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/castello_velo.gdshader")
		sm.render_priority = 5
		mi.material_override = sm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vista.add_child(mi)
		veli.append([mi, 1.0])
	for p: Dictionary in carica()["punti"]:
		var b := _b()
		b.mat = 0
		var alto := 0.0
		match str(p["k"]):
			"doc":
				b.box(Transform3D(Basis(Vector3.UP, 0.3), Vector3(0, 0.05, 0)), Vector3(0.5, 0.02, 0.66), Color(0.78, 0.72, 0.56), 0.02)
				b.box(Transform3D(Basis(Vector3.UP, 0.1), Vector3(0.03, 0.075, 0.02)), Vector3(0.48, 0.02, 0.62), Color(0.86, 0.8, 0.64, 0.8), 0.02)
				for i in 5:
					b.box(Transform3D(Basis(Vector3.UP, 0.1), Vector3(0.03, 0.09, -0.2 + i * 0.1)), Vector3(0.34, 0.006, 0.025), Color(0.12, 0.08, 0.07), 0.0)
			"oggetto":
				alto = 0.55
				if p["nome"] in ["ore", "minuti"]:
					var l := 1.05 if p["nome"] == "minuti" else 0.75
					b.box(Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3.ZERO), Vector3(0.1, 0.05, l), Color(0.5, 0.52, 0.58, 0.85), 0.03)
					b.box(Transform3D(Basis(Vector3.RIGHT, 0.5) * Basis(Vector3.UP, PI * 0.25), Vector3(0, 0.12, -l * 0.3)), Vector3(0.2, 0.06, 0.2), oro, 0.03)
				elif p["nome"] == "spartito":
					b.box(Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3.ZERO), Vector3(0.6, 0.03, 0.5), Color(0.86, 0.8, 0.64, 0.8), 0.02)
				else:
					var gr := 1.5 if p["nome"] == "carica" else 1.0
					var oc := Color(0.75, 0.55, 0.18, 0.75)
					b.box(Transform3D(Basis.IDENTITY, Vector3(0, 0, 0)), Vector3(0.05, 0.05, 0.42) * gr, oc, 0.02)
					b.palla(Vector3(0, 0, -0.27 * gr), Vector3(0.13, 0.04, 0.12) * gr, oc, 9, 4)
					for i in 2:
						b.box(Transform3D(Basis.IDENTITY, Vector3(0.08 * gr, 0, (0.1 + i * 0.09) * gr)), Vector3(0.12, 0.04, 0.05) * gr, oc, 0.02)
			"premio":
				b.mat = W3DBuilder.M_WOOD
				b.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.22, 0)), Vector3(0.8, 0.44, 0.5), legno * 1.2, 0.05)
				b.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)), Vector3(0.84, 0.14, 0.54), legno * 1.5, 0.05)
				b.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.42, 0.27)), Vector3(0.16, 0.2, 0.05), oro, 0.02)
			"cordone":
				b.box(Transform3D(Basis.IDENTITY, Vector3(0, 1.9, 0)), Vector3(0.09, 1.7, 0.09), Color(0.42, 0.06, 0.08), 0.05)
				b.palla(Vector3(0, 1.0, 0), Vector3(0.11, 0.15, 0.11), oro, 8, 5)
			"scala":
				if str(p["nome"]) == "Botola":
					b.mat = W3DBuilder.M_WOOD
					b.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0)), Vector3(1.3, 0.08, 1.3), legno, 0.06)
					b.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.11, 0)), Vector3(1.0, 0.05, 1.0), Color(0.02, 0.018, 0.02), 0.0)
					for i in 4:
						b.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.15, -0.36 + i * 0.24)), Vector3(1.0, 0.05, 0.1), legno * 1.5, 0.05)
				elif str(p["nome"]) == "Pianerottolo":      # la testa dello scalone: i gradini scendono nel buio
					b.mat = 0
					for i in 8:
						b.box(Transform3D(Basis.IDENTITY, Vector3(-0.35 - i * 0.24, 0.07 - i * 0.004, 0)), Vector3(0.22, 0.05, 2.6), Color(0.13, 0.125, 0.135) * pow(0.72, i), 0.02)
						b.box(Transform3D(Basis.IDENTITY, Vector3(-0.35 - i * 0.24, 0.1 - i * 0.004, 0)), Vector3(0.2, 0.02, 1.5), Color(0.2, 0.02, 0.03) * pow(0.72, i), 0.0)
					for z in [-1.45, 1.45]:
						b.box(Transform3D(Basis.IDENTITY, Vector3(-1.2, 0.95, z)), Vector3(2.1, 0.09, 0.14), legno * 1.8, 0.03)
						for i in 8:
							b.box(Transform3D(Basis.IDENTITY, Vector3(-0.35 - i * 0.24, 0.5, z)), Vector3(0.06, 0.9, 0.06), legno * 1.3, 0.03)
						b.palla(Vector3(-0.1, 1.15, z), Vector3(0.13, 0.16, 0.13), oro, 8, 6)
				elif str(p["nome"]) in ["CappellaCripta", "CriptaCappella"]:      # la lastra spostata sopra i gradini
					b.mat = 0
					for i in 5:
						b.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.06, -0.55 + i * 0.26)), Vector3(1.1, 0.05, 0.22), Color(0.14, 0.14, 0.16) * pow(0.6, i), 0.02)
					b.box(Transform3D(Basis(Vector3.UP, 0.35), Vector3(0.75, 0.1, 0.1)), Vector3(0.7, 0.14, 1.5), Color(0.27, 0.27, 0.31), 0.05)
			"uscita":
				b.mat = W3DBuilder.M_WOOD
				for s in [-1.0, 1.0]:
					b.box(Transform3D(Basis.IDENTITY, Vector3(s * 0.72, 0.06, 0.55)), Vector3(1.36, 0.1, 0.5), legno * 0.8, 0.05)
				b.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.03, -0.1)), Vector3(2.4, 0.03, 0.8), Color(0.16, 0.14, 0.12), 0.08)
		if b.v.size() > 0:
			var n := Node3D.new()
			n.position = Vector3(p["pos"].x / 16.0, alto, p["pos"].y / 16.0)
			n.add_child(_mesh(b, sk))
			vista.add_child(n)
			cose[p["nome"]] = n
			if p["k"] == "oggetto":
				n.set_meta("gira", true)
				n.visible = not ha(main, p["nome"])
			elif p["k"] == "premio":
				n.visible = not _f("premio_" + str(p["nome"]))
			if p["k"] in ["oggetto", "doc"]:      # un alone basso: si nota senza una freccia
				var al := MeshInstance3D.new()
				var qm := PlaneMesh.new()
				qm.size = Vector2(1.7, 1.7)
				al.mesh = qm
				var gm := W3DFx.glow_mat(Color(1.0, 0.8, 0.45) if p["k"] == "oggetto" else Color(0.7, 0.75, 0.9), true).duplicate() as ShaderMaterial
				gm.set_shader_parameter("fade", 0.38 if p["k"] == "oggetto" else 0.22)
				al.material_override = gm
				al.position.y = 0.07 - alto
				n.add_child(al)
	_costruisci_vivi(sk)
	var bar := punto("Barone")
	_figura(sk, "barone", bar, not _f("fine"))
	for p: Dictionary in punti("bimba"):
		_figura(sk, "ottavia", p, false)
	var i := 0
	for p: Dictionary in punti("invitato"):
		var su: bool = (p["pos"] as Vector2).y < (punto("minuti")["pos"] as Vector2).y - 24.0
		_figura(sk, "invitato" if i % 2 == 0 else "invitata", p, not _f("festa"), Vector2.DOWN if su else Vector2.UP)
		i += 1
	f_luce = OmniLight3D.new()
	f_luce.light_color = Color(1.0, 0.72, 0.38)
	f_luce.omni_range = 5.5
	f_luce.shadow_enabled = true
	f_luce.visible = false
	vista.add_child(f_luce)
	# le lancette sul quadrante inclinato (InterniPezzi._orologio_malora)
	var o := punto("Orologio")
	var perno := Node3D.new()
	var r13: Rect2i = carica()["stanze"][TORRE]
	perno.position = Vector3(o["pos"].x / 16.0, 1.8, r13.position.y + 1.13)
	perno.rotation.x = deg_to_rad(62)
	vista.add_child(perno)
	for e in [["ore", 0.62, 0.13], ["minuti", 0.95, 0.09]]:
		var b := _b()
		b.mat = 0
		b.box(Transform3D(Basis.IDENTITY, Vector3(0, 0.19, -float(e[1]) * 0.45)), Vector3(e[2], 0.04, e[1]), Color(0.05, 0.05, 0.07), 0.02)
		var n := _mesh(b, sk)
		perno.add_child(n)
		n.rotation.y = 0.0 if e[0] == "ore" else 0.104
		mani[e[0]] = n
