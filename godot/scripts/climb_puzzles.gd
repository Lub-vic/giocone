class_name ClimbPuzzles
extends RefCounted
## LE FRATTURE E GLI ENIGMI DELLA SCALATA, le regole (la vista e' in climb_puzzle_view.gd). La torre e' divisa in cinque
## tratti, ognuno chiuso da un enigma. Ogni tratto ha una FRATTURA del Cronotone spenta: la caricano le scintille dei suoi
## difensori. Quando e' piena sputa un oggetto A CASO (il Cronotone non lascia mai scegliere): gli enigmi non chiedono un
## oggetto preciso ma una QUALITA' (peso, pulizia, vela, fuoco, metallo), e ogni oggetto che ce l'ha funziona a modo suo.
## Quello inutile va negli anacronismi per la forgia, la frattura si richiude e arriva un'ondata piu' piccola; al terzo
## tentativo quello utile e' garantito, come nel resto del gioco. La carica personale del Cronotone non si tocca.

const NEED := 3                 # scintille per aprire una frattura (una per difensore abbattuto)
const RETRY := 2                # dopo un oggetto inutile l'ondata e' piu' piccola
const LUCK := 0.34              # quante volte esce un oggetto utile
const SURE := 3                 # a questo tentativo l'oggetto utile e' garantito
const DRAW_TIME := 1.5          # quanto gira la frattura prima di sputarlo
const GUARDS_ALIVE := 2         # quanti difensori insieme
const GUARD_EVERY := 2.2
const WAKE := 100.0             # a che distanza la frattura chiama i suoi difensori
const REACH := 10.0             # da quanto vicino la si apre

## f: rampa; at: dove sta la frattura, dall'imbocco della rampa; span: dove si muovono i difensori (mai sulle passerelle)
const GATES := [
	{"f": 1, "kind": "peso", "at": 168.0, "span": [100.0, 208.0]},
	{"f": 3, "kind": "campane", "at": 150.0, "span": [96.0, 206.0]},
	{"f": 5, "kind": "vento", "at": 140.0, "span": [96.0, 186.0]},
	{"f": 7, "kind": "buio", "at": 120.0, "span": [40.0, 198.0]},
	{"f": 11, "kind": "fulmine", "at": 86.0, "span": [4.0, 92.0]},
]
const SECTION_STARTS := [2, 4, 6, 8]       # le rampe da cui si riparte (la prima e' la 0)

## per ogni enigma, gli oggetti che hanno la qualita' richiesta e come la usano
const USEFUL := {
	"peso": {"ferrostiro": "IL FERRO DA STIRO PIOMBA NEL CESTO.", "pentola": "UNA PENTOLA DI GHISA: IL CESTO SCRICCHIOLA.",
			"aspirapolvere": "L'ASPIRAPOLVERE PESA COME UN VITELLO. NEL CESTO.", "mazza": "NON UNA MAZZA: UN FASCIO. NEL CESTO.",
			"mattarello": "MATTARELLO DI MARMO. FINALMENTE SERVE A QUALCOSA.", "padella": "PADELLA DI FERRO PIENO. GIU' NEL CESTO.",
			"secchio": "IL SECCHIO ESCE PIENO D'ACQUA PIOVANA: PESA IL GIUSTO.", "casco_moto": "UN CASCO PIENO DI BULLONI. PESA ECCOME."},
	"campane": {"aspirapolvere": "L'ASPIRAPOLVERE SI INGOIA ANNI DI SPORCO.", "phon": "IL PHON SOFFIA VIA LA POLVERE. SENZA PRESA, MA SOFFIA.",
			"secchio": "UNA SECCHIATA D'ACQUA SULL'INCISIONE. PULITA.", "cuscino": "COL CUSCINO STROFINI TUTTO. ADDIO FEDERA.",
			"frullatore": "IL FRULLATORE GRATTA VIA ANCHE LE ERBACCE.", "racchetta": "USATA DA BATTIPANNI, LA RACCHETTA SCROSTA TUTTO."},
	"vento": {"ombrello": "L'OMBRELLO SI APRE E TIRA VERSO L'ALTO.", "giubbotto": "IL GIUBBOTTO APERTO FA DA VELA.",
			"cuscino": "LA FEDERA SI GONFIA COME UN PALLONE.", "skateboard": "LO SKATE SOTTO I PIEDI: SI SURFA IL VENTO."},
	"buio": {"candeliere": "IL CANDELIERE ARRIVA GIA' ACCESO: LA MAGIA NE PORTA IL FUOCO.", "lampadario": "IL LAMPADARIO SFAVILLA: LA MAGIA ORA ACCENDE.",
			"tostapane": "IL TOSTAPANE SPUTA BRACI. VANNO BENE LO STESSO.", "phon": "IL PHON PRENDE FUOCO. PER UNA VOLTA E' UTILE.",
			"ferrostiro": "IL FERRO E' ROVENTE: LA MAGIA NE PRENDE IL CALORE.", "batteria": "LA BATTERIA SCINTILLA: LA MAGIA ORA DA' FUOCO."},
	"fulmine": {"pentola": "TRE PENTOLE SI APPENDONO AI GANCI.", "padella": "TRE PADELLE SI APPENDONO AI GANCI.", "secchio": "TRE SECCHI DI LATTA SUI GANCI.",
			"tostapane": "TRE TOSTAPANE CROMATI SUI GANCI.", "candeliere": "TRE CANDELIERI D'OTTONE SUI GANCI.", "asta_selfie": "TRE ASTE D'ACCIAIO FANNO DA PARAFULMINI.",
			"chitarra": "TRE CHITARRE ELETTRICHE SUI GANCI. SI SENTE GIA' IL RONZIO.", "frullatore": "TRE FRULLATORI D'ACCIAIO SUI GANCI."},
}
## perche' quello uscito non serve
const MISS := {"peso": "NEL CESTO NON PESA ABBASTANZA.", "campane": "CON QUESTO L'INCISIONE NON SI PULISCE.", "vento": "NEL VENTO NON FA DA VELA.",
		"buio": "NE' FUOCO NE' LUCE.", "fulmine": "NON E' METALLO CHE TENGA UN FULMINE."}
## il compito del tratto, prima che la frattura sia aperta
const INTRO := {"peso": "LA SCALA E' CROLLATA. RESTA UN MONTACARICHI COL CESTO VUOTO.", "campane": "UNA GRATA CHIUDE LA SCALA. TRE CAMPANELLE, E UN'INCISIONE SEPOLTA NELLO SPORCO.",
		"vento": "LA SCALA NON C'E' PIU'. DA QUEL PUNTO SOFFIA UN VENTO CHE TIRA VERSO L'ALTO.", "buio": "QUI NON C'E' UNA TORCIA ACCESA. E NEMMENO UNA SCALA.",
		"fulmine": "IL BARATTOLO E' SIGILLATO. TRE GANCI VUOTI PENDONO DALLE CATENE."}
## cosa fare dopo che e' uscito un oggetto utile
const THEN := {"peso": "SALI SULLA PEDANA E TIENITI PRONTO: ARRIVANO I CORVI.",
		"campane": "COLPISCI LE CAMPANELLE NELL'ORDINE DELL'INCISIONE: GIRA ATTORNO ALLA TORRE.",
		"vento": "ENTRA NEL VENTO ED EVITA LE MENSOLE.", "buio": "ACCENDI I QUATTRO BRACIERI PRIMA CHE IL VENTO LI SPENGA.",
		"fulmine": "FANNO DA SPECCHI: COLPIRNE UNO FA GIRARE ANCHE IL SUCCESSIVO."}

# 1, il contrappeso
const LIFT_SPEED := 4.6
const LIFT_LOAD := 1.4          # quanto ci mette il ferro a cadere nel cesto
const LIFT_CROWS := 2.4
# 2, le tre campanelle (dall'imbocco: stanno su tre muri diversi)
const BELL_AT := [24.0, 132.0, 262.0]
const SYMBOLS := ["LUNA", "STELLA", "TESCHIO"]
const PLAQUE_AT := 100.0
# 3, il vento
const GLIDE_RISE := 10.0
const GLIDE_STEER := 28.0
const GLIDE_GUST := 8.0
const GLIDE_TOP := 96.0
const GLIDE_HEAD := 12.0        # quanto e' alto Kilgore ai fini delle mensole
const GLIDE_LEFT := 40.0
const GLIDE_RIGHT := 34.0
## [spostamento, quota, mezza larghezza]: distanziate in quota, cosi' si scansano una alla volta
const LEDGES := [[-4.0, 32.0, 11.0], [20.0, 50.0, 10.0], [-27.0, 68.0, 12.0], [9.0, 86.0, 11.0]]
const ROCKS := 2.5              # ogni quanto cade qualcosa dall'alto
# 4, il lato buio
const BRAZIER_AT := [30.0, 92.0, 178.0, 266.0]
const BURN := 16.0
# 5, il fulmine
const PAN_AT := [14.0, 38.0, 62.0]
const PAN_WAIT := 1.7

var rules                       # ClimbRules
var list: Array = []
var order: Array = [0, 1, 2]    # l'ordine delle campanelle
var _held := 0.0
var _gust_msg := 0.0


func setup(r) -> void:
	rules = r
	list.clear()
	for row: Dictionary in GATES:
		var g := {"f": int(row["f"]), "kind": str(row["kind"]), "item": "", "solved": false, "misses": 0, "last": ""}
		g["u"] = float(r.floors[g["f"]]["a"]) + float(row["at"])
		g["lo"] = float(r.floors[g["f"]]["a"]) + float(row["span"][0])
		g["hi"] = float(r.floors[g["f"]]["a"]) + float(row["span"][1])
		list.append(g)
		_clear(g)
	shuffle()


## l'ordine delle campanelle e il verso giusto delle pentole: si estraggono una volta per partita
func shuffle() -> void:
	order = [0, 1, 2]
	for i in range(2, 0, -1):
		var j: int = rules.rng.randi_range(0, i)
		var keep: int = order[i]
		order[i] = order[j]
		order[j] = keep
	var g: Dictionary = list[4]
	g["want"] = [rules.rng.randi_range(0, 2), rules.rng.randi_range(0, 2), rules.rng.randi_range(0, 2)]
	g["val"] = [(int(g["want"][0]) + rules.rng.randi_range(1, 2)) % 3, rules.rng.randi_range(0, 2), rules.rng.randi_range(0, 2)]


func _clear(g: Dictionary) -> void:
	g["state"] = "spenta"
	g["sparks"] = 0
	g["woken"] = false
	g["need"] = NEED if int(g["misses"]) == 0 else RETRY
	g["item"] = ""
	g["queue"] = 0
	g["wait"] = 0.0
	g["t0"] = -1.0              # quando e' arrivato l'oggetto giusto
	g["progress"] = 0           # campanelle suonate in ordine
	g["lit"] = [-1.0, -1.0, -1.0, -1.0]
	g["done_t"] = -1.0          # pentole allineate: il fulmine sta per partire
	g["ride"] = 0.0
	g["next"] = 0.0
	g["side"] = 1.0


## si riparte: i tratti non risolti tornano da capo (quelli risolti restano aperti)
func reset_unsolved() -> void:
	for g: Dictionary in list:
		if not g["solved"]:
			_clear(g)


## per le prove e per il menu debug: i primi "n" enigmi come gia' risolti
func solve_before(n: int) -> void:
	for i in mini(n, list.size()):
		list[i]["solved"] = true
		list[i]["state"] = "usata"
		list[i]["t0"] = -100.0
		if str(list[i]["item"]) == "":
			list[i]["item"] = (USEFUL[list[i]["kind"]] as Dictionary).keys()[0]


func solve_all() -> void:
	solve_before(list.size())


func gate_on(f: int) -> Dictionary:
	for g: Dictionary in list:
		if int(g["f"]) == f:
			return g
	return {}


func of(kind: String) -> Dictionary:
	for g: Dictionary in list:
		if g["kind"] == kind:
			return g
	return {}


func has_item(g: Dictionary) -> bool:
	return g["state"] == "usata"


## dove sta il passaggio chiuso (la scala crollata, il montacarichi, la colonna di vento)
func way_u(g: Dictionary) -> float:
	return float(rules.good_ladder(g["f"])["u"])


func spot_u(g: Dictionary, offset: float) -> float:
	return float(rules.floors[g["f"]]["a"]) + offset


## la scala di questa rampa si puo' salire come una scala normale?
func ladder_open(l: Dictionary) -> bool:
	if bool(l["broken"]):
		return true
	var g := gate_on(l["from"])
	if g.is_empty():
		return true
	match str(g["kind"]):
		"campane":
			return g["solved"]
		"buio":
			return g["solved"] or all_lit(g)
		"peso", "vento":
			return false        # non e' una scala: montacarichi e vento
	return true


func lift_ready(g: Dictionary) -> bool:
	return g["solved"] or (has_item(g) and rules.t - float(g["t0"]) >= LIFT_LOAD)


func brazier_on(g: Dictionary, i: int) -> bool:
	return g["solved"] or (float(g["lit"][i]) >= 0.0 and rules.t - float(g["lit"][i]) < BURN)


func all_lit(g: Dictionary) -> bool:
	for i in BRAZIER_AT.size():
		if not brazier_on(g, i):
			return false
	return true


## quante pentole, partendo dalla prima, mandano il raggio nel verso giusto
func beam_depth(g: Dictionary) -> int:
	var n := 0
	while n < PAN_AT.size() and (g["solved"] or int(g["val"][n]) == int(g["want"][n])):
		n += 1
	return n


func _solve(g: Dictionary) -> void:
	if g["solved"]:
		return
	g["solved"] = true
	g["state"] = "usata"
	rules.emit("risolto", rules.h["u"], float(rules.h["y"]) + 20.0, 120)


# ------------------------------------------------------------------ i difensori e le scintille
func _guards_alive(f: int) -> int:
	var n := 0
	for w: Dictionary in rules.foes:
		if int(w.get("guard", -1)) == f and float(w["dead"]) <= 0.0:
			n += 1
	return n


func _spawn_guard(g: Dictionary) -> void:
	var f: int = g["f"]
	var lo: float = g["lo"]
	var hi: float = g["hi"]
	# lontano da Kilgore: esce dal capo del tratto piu' distante da lui
	var far := hi - 8.0 if absf(hi - float(rules.h["u"])) > absf(lo - float(rules.h["u"])) else lo + 8.0
	var u := clampf(far + rules.rng.randf_range(-6.0, 6.0), lo, hi)
	var kind := "scheletro" if (int(g["queue"]) % 2) == 0 else "sagrestano"
	rules.add_foe(f, kind, lo, hi, u, f)
	rules.emit("presidio", u, rules.floor_y(f, u))


## un difensore e' caduto: la sua scintilla vola nella frattura
func guard_down(w: Dictionary) -> void:
	var g := gate_on(int(w["guard"]))
	if g.is_empty() or g["state"] != "spenta":
		return
	g["sparks"] = int(g["sparks"]) + 1
	rules.emit("scintilla", w["u"], float(w["y"]) + 12.0, list.find(g))
	if int(g["sparks"]) >= int(g["need"]):
		g["state"] = "pronta"
		rules.emit("frattura", g["u"], rules.floor_y(g["f"], g["u"]) + 24.0, list.find(g))


## si apre la frattura: l'oggetto e' deciso dal caso, e si vede dopo il giro
func _open(g: Dictionary) -> void:
	var useful: Array = (USEFUL[g["kind"]] as Dictionary).keys()
	var sure: bool = int(g["misses"]) >= SURE - 1
	if sure or rules.rng.randf() < LUCK:
		g["last"] = useful[rules.rng.randi_range(0, useful.size() - 1)]
	else:
		var junk: Array = Chrono.JUNK.keys().filter(func(id): return not useful.has(id))
		g["last"] = junk[rules.rng.randi_range(0, junk.size() - 1)]
	g["state"] = "estrae"
	g["t0"] = rules.t
	rules.emit("giro", g["u"], rules.floor_y(g["f"], g["u"]) + 24.0, list.find(g))


func _resolve(g: Dictionary) -> void:
	var i := list.find(g)
	var at_y: float = rules.floor_y(g["f"], g["u"]) + 24.0
	if (USEFUL[g["kind"]] as Dictionary).has(g["last"]):
		g["item"] = g["last"]
		g["state"] = "usata"
		g["t0"] = rules.t
		rules.emit("evocato", g["u"], at_y, i)
	else:
		g["misses"] = int(g["misses"]) + 1
		g["state"] = "spenta"
		g["sparks"] = 0
		g["need"] = RETRY
		g["queue"] = RETRY
		g["wait"] = 1.6
		rules.emit("inutile", g["u"], at_y, i)


static func item_name(id: String) -> String:
	return str(Chrono.JUNK[id]["n"]) if Chrono.JUNK.has(id) else id.to_upper()


# ------------------------------------------------------------------ il passo
func update(dt: float, inp: Dictionary) -> void:
	_gust_msg = maxf(0.0, _gust_msg - dt)
	var h: Dictionary = rules.h
	if h["state"] == "dead":
		return
	for g: Dictionary in list:
		if g["solved"]:
			continue
		var near: bool = int(h["f"]) == int(g["f"]) and absf(float(h["u"]) - float(g["u"])) < WAKE and h["state"] == "walk"
		if near and not g["woken"]:
			g["woken"] = true
			g["queue"] = g["need"]
			g["wait"] = 0.7
			rules.emit("tratto_enigma", h["u"], h["y"], list.find(g))
		if g["state"] == "spenta" and int(g["queue"]) > 0 and not rules.no_foes:
			g["wait"] = float(g["wait"]) - dt
			if float(g["wait"]) <= 0.0 and _guards_alive(g["f"]) < GUARDS_ALIVE:
				_spawn_guard(g)
				g["queue"] = int(g["queue"]) - 1
				g["wait"] = GUARD_EVERY
		elif g["state"] == "spenta" and rules.no_foes and g["woken"]:      # prove senza nemici: la frattura e' gia' piena
			g["sparks"] = g["need"]
			g["state"] = "pronta"
		if g["state"] == "pronta" and bool(inp.get("use", false)) and h["state"] == "walk" and int(h["f"]) == int(g["f"]) and absf(float(h["u"]) - float(g["u"])) < REACH:
			_open(g)
		if g["state"] == "estrae" and rules.t - float(g["t0"]) >= DRAW_TIME:
			_resolve(g)
		if g["kind"] == "buio" and has_item(g):
			for i in BRAZIER_AT.size():
				if float(g["lit"][i]) >= 0.0 and rules.t - float(g["lit"][i]) >= BURN:
					g["lit"][i] = -1.0
					rules.emit("soffio", spot_u(g, BRAZIER_AT[i]), rules.floor_y(g["f"], spot_u(g, BRAZIER_AT[i])) + 11.0)
		if g["kind"] == "fulmine" and float(g["done_t"]) >= 0.0 and rules.t - float(g["done_t"]) >= PAN_WAIT:
			rules.emit("sigillo", rules.goal_u, rules.floor_y(rules.top, rules.goal_u) + 10.0)
			_solve(g)
	_wind(dt)


## senza ombrello la colonna di vento ributta indietro
func _wind(dt: float) -> void:
	var g := of("vento")
	var h: Dictionary = rules.h
	if has_item(g) or int(h["f"]) != int(g["f"]) or h["state"] != "walk":
		return
	var col := way_u(g)
	if float(h["u"]) > col - 14.0:
		h["u"] = float(h["u"]) - (rules.WALK + 18.0) * dt
		if _gust_msg <= 0.0:
			_gust_msg = 2.5
			rules.emit("raffica", col, rules.floor_y(g["f"], col) + 12.0)


## premendo "su" davanti al passaggio chiuso: montacarichi e vento partono da qui
func try_enter(h: Dictionary) -> bool:
	var g := gate_on(h["f"])
	if g.is_empty() or not (g["kind"] in ["peso", "vento"]) or absf(float(h["u"]) - way_u(g)) > 7.0:
		return false
	if g["kind"] == "peso" and lift_ready(g):
		h["state"] = "lift"
		h["u"] = way_u(g)
		g["next"] = 0.9
		g["side"] = 1.0
		rules.emit("montacarichi", h["u"], h["y"])
		return true
	if g["kind"] == "vento" and has_item(g):
		h["state"] = "glide"
		h["gv"] = GLIDE_RISE
		g["next"] = 1.4
		rules.emit("decollo", h["u"], h["y"])
		return true
	return false


## il montacarichi sale da solo; intanto ci si difende
func lift_step(dt: float, inp: Dictionary) -> void:
	var g := of("peso")
	var h: Dictionary = rules.h
	var dir: float = signf(float(inp.get("dir", 0.0))) if absf(float(inp.get("dir", 0.0))) > 0.3 else 0.0
	if dir != 0.0:
		h["face"] = dir
	h["moving"] = false
	h["y"] = float(h["y"]) + LIFT_SPEED * dt
	g["next"] = float(g["next"]) - dt
	if float(g["next"]) <= 0.0 and not g["solved"] and not rules.no_foes:
		g["next"] = LIFT_CROWS
		g["side"] = -float(g["side"])
		rules.spawn_crow(-float(g["side"]), 96.0, 26.0)
	var l: Dictionary = rules.good_ladder(g["f"])
	if float(h["y"]) >= rules.ladder_top(l):
		h["y"] = rules.ladder_top(l)
		h["f"] = int(g["f"]) + 1
		h["state"] = "walk"
		_solve(g)
		rules.arrive()


## si plana nel vento: si sale da soli, si sceglie solo dove andare
func glide_step(dt: float, inp: Dictionary) -> void:
	var g := of("vento")
	var h: Dictionary = rules.h
	var col := way_u(g)
	var low: float = rules.floor_y(g["f"], col)
	var dir: float = signf(float(inp.get("dir", 0.0))) if absf(float(inp.get("dir", 0.0))) > 0.3 else 0.0
	if dir != 0.0:
		h["face"] = dir
	var gust := sin(rules.t * 1.7) * GLIDE_GUST
	h["u"] = clampf(float(h["u"]) + (dir * GLIDE_STEER + gust) * dt, col - GLIDE_LEFT, col + GLIDE_RIGHT)
	h["gv"] = move_toward(float(h["gv"]), GLIDE_RISE, 46.0 * dt)
	var before: float = h["y"]
	h["y"] = before + float(h["gv"]) * dt
	for ledge: Array in LEDGES:
		var lu: float = col + float(ledge[0])
		var ly: float = low + float(ledge[1])
		if absf(float(h["u"]) - lu) < float(ledge[2]) + 2.5 and float(h["y"]) + GLIDE_HEAD > ly - 2.0 and float(h["y"]) < ly + 2.0 and float(h["gv"]) > 0.0:
			h["gv"] = -22.0
			if float(h["inv"]) <= 0.0:
				h["inv"] = 1.0
				rules.emit("male", h["u"], float(h["y"]) + 14.0, int(rules.HURT_LEDGE * 100.0))
	g["next"] = float(g["next"]) - dt
	if float(g["next"]) <= 0.0 and not g["solved"] and not rules.no_bells:
		g["next"] = ROCKS * rules.rng.randf_range(0.75, 1.35)
		rules.drop_bell(clampf(float(h["u"]) + rules.rng.randf_range(-16.0, 16.0), col - GLIDE_LEFT, col + GLIDE_RIGHT), float(h["y"]) + 62.0, g["f"])
	if float(h["y"]) >= low + GLIDE_TOP:
		# in cima alla colonna l'ombrello fa da paracadute fino alla passerella di sopra
		h["state"] = "air"
		h["umbrella"] = true
		h["vy"] = 0.0
		h["vu"] = 0.0
		h["fall"] = h["y"]
	elif float(h["gv"]) < 0.0 and float(h["y"]) <= rules.floor_y(g["f"], h["u"]):
		h["u"] = minf(float(h["u"]), float(rules.floors[g["f"]]["b"]) - 4.0)
		h["y"] = rules.floor_y(g["f"], h["u"])
		h["state"] = "walk"


## un colpo di magia in volo tocca qualcosa degli enigmi?
func bolt_hit(m: Dictionary) -> bool:
	var f_now: int = rules.h["f"]
	var g := gate_on(f_now)
	if g.is_empty() or g["solved"]:
		return false
	var base_y: float = rules.floor_y(f_now, m["u"])
	if float(m["y"]) < base_y + 5.0 or float(m["y"]) > base_y + 18.0:
		return false
	match str(g["kind"]):
		"campane":
			for i in BELL_AT.size():
				if absf(float(m["u"]) - spot_u(g, BELL_AT[i])) < 5.0:
					_strike(g, i)
					return true
		"buio":
			for i2 in BRAZIER_AT.size():
				if absf(float(m["u"]) - spot_u(g, BRAZIER_AT[i2])) < 5.0:
					if has_item(g):
						g["lit"][i2] = rules.t
						rules.emit("braciere", spot_u(g, BRAZIER_AT[i2]), base_y + 11.0, i2)
					else:
						rules.emit("rimbalzo", m["u"], m["y"])
					return true
		"fulmine":
			for i3 in PAN_AT.size():
				if absf(float(m["u"]) - spot_u(g, PAN_AT[i3])) < 5.0:
					if has_item(g) and float(g["done_t"]) < 0.0:
						_turn(g, i3)
					else:
						return false
					return true
	return false


func _strike(g: Dictionary, i: int) -> void:
	var u := spot_u(g, BELL_AT[i])
	var y: float = rules.floor_y(g["f"], u) + 11.0
	if not has_item(g):
		rules.emit("toc", u, y, i)
		return
	if i == int(order[int(g["progress"])]):
		g["progress"] = int(g["progress"]) + 1
		rules.emit("rintocco", u, y, i)
		if int(g["progress"]) >= 3:
			_solve(g)
	else:
		g["progress"] = 0
		rules.emit("stonata", u, y, i)
		if not rules.no_bells:
			rules.spawn_bell()
		if not rules.no_foes:
			rules.spawn_crow(-1.0, 118.0, 42.0)


## colpire una pentola la fa girare, e fa girare anche quella dopo
func _turn(g: Dictionary, i: int) -> void:
	for k in [i, i + 1]:
		if k < PAN_AT.size():
			g["val"][k] = (int(g["val"][k]) + 1) % 3
	rules.emit("pentola", spot_u(g, PAN_AT[i]), rules.floor_y(g["f"], spot_u(g, PAN_AT[i])) + 11.0, i)
	if beam_depth(g) == PAN_AT.size():
		g["done_t"] = rules.t
		rules.emit("allineate", spot_u(g, PAN_AT[2]), rules.floor_y(g["f"], spot_u(g, PAN_AT[2])) + 11.0)


## la riga di istruzioni per l'interfaccia, mentre si e' nel tratto di un enigma
func hint() -> String:
	var g := gate_on(rules.h["f"])
	if g.is_empty() or g["solved"] or not g["woken"]:
		return ""
	match str(g["state"]):
		"spenta":
			return "FRATTURA SPENTA: ABBATTI I DIFENSORI  %d/%d" % [g["sparks"], g["need"]]
		"pronta":
			return "LA FRATTURA E' APERTA: RAGGIUNGILA"
		"estrae":
			return ""
	match str(g["kind"]):
		"peso":
			return "SALI SULLA PEDANA E PREMI SU"
		"campane":
			var words: Array = []
			for i in order:
				words.append(SYMBOLS[int(i)])
			return "INCISIONE: %s, %s, %s   (%d/3)" % [words[0], words[1], words[2], g["progress"]]
		"vento":
			return "VAI NEL VENTO E PREMI SU, POI GUIDATI"
		"buio":
			var on := 0
			for i2 in BRAZIER_AT.size():
				if brazier_on(g, i2):
					on += 1
			return "GLI APPIGLI SI VEDONO: SALI" if on == BRAZIER_AT.size() else "MAGIA DI FUOCO: BRACIERI %d/4, IL VENTO LI SPEGNE" % on
		"fulmine":
			return "IL FULMINE STA PER PARTIRE..." if float(g["done_t"]) >= 0.0 else "COLPISCI GLI SPECCHI: OGNUNO GIRA ANCHE IL SUCCESSIVO"
	return ""


# ------------------------------------------------------------------ il giocatore delle prove
## dove deve andare e cosa deve fare per l'enigma della rampa in cui si trova: {u, do, face}, oppure niente
func want() -> Dictionary:
	var h: Dictionary = rules.h
	var g := gate_on(h["f"])
	if g.is_empty() or g["solved"]:
		return {}
	match str(g["state"]):
		"spenta":
			return {"u": g["u"], "do": "wait"}
		"pronta":
			return {"u": g["u"], "do": "use"}
		"estrae":
			return {"u": g["u"], "do": "wait"}
	match str(g["kind"]):
		"peso", "vento":
			return {"u": way_u(g), "do": "up" if g["kind"] == "vento" or lift_ready(g) else "wait"}
		"campane":
			return _shoot_from(g, spot_u(g, BELL_AT[int(order[int(g["progress"])])]), 18.0)
		"buio":
			for i in BRAZIER_AT.size():
				if not brazier_on(g, i):
					return _shoot_from(g, spot_u(g, BRAZIER_AT[i]), 18.0)
			return {"u": way_u(g), "do": "up"}
		"fulmine":
			if float(g["done_t"]) >= 0.0:
				return {"u": h["u"], "do": "wait"}
			return _shoot_from(g, spot_u(g, PAN_AT[beam_depth(g)]), 12.0)
	return {}


func _shoot_from(g: Dictionary, target: float, back: float) -> Dictionary:
	var f: int = g["f"]
	var from := target - back
	var face := 1.0
	if from < float(rules.floors[f]["a"]) + 1.0 or not rules.gap_at(f, from).is_empty():
		from = target + back
		face = -1.0
	return {"u": from, "do": "fire", "face": face}


## nel vento: scansa la prossima mensola
func glide_think() -> float:
	var g := of("vento")
	var h: Dictionary = rules.h
	var col := way_u(g)
	var low: float = rules.floor_y(g["f"], col)
	for ledge: Array in LEDGES:
		if float(h["y"]) > low + float(ledge[1]) + 2.0:
			continue
		var lu: float = col + float(ledge[0])
		var half: float = float(ledge[2]) + 7.0
		if absf(float(h["u"]) - lu) >= half:
			return 0.0
		var left := lu - half - 1.0
		var right := lu + half + 1.0
		var goal := left
		if left < col - GLIDE_LEFT or (right <= col + GLIDE_RIGHT and absf(right - float(h["u"])) < absf(left - float(h["u"]))):
			goal = right
		return signf(goal - float(h["u"]))
	return 0.0
