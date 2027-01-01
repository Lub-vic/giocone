class_name Tempo
extends Node2D
## IL TEMPO SI SPOSTA (31 dic): prova, accesa dal menu debug. `ovunque` = in tutto il gioco (nemici, oggetti del mondo e
## dei sotterranei); senza, solo nella Stanza del tempo. Il tempo si toglie a una cosa e si mette in
## un'altra, a scelta: si mira a una cosa ma cambia tutta la zona attorno, ogni cosa secondo il suo materiale; grilletto sinistro (tenuto) toglie anni, destro (tenuto, poi lasciato) li mette. A scatti.
## Non regala niente: si mettono solo anni tolti a qualcosa, chi li porta invecchia e rallenta, un colpo preso mentre si
## toglie fa perdere tutto, chi muore di tempo non lascia istanti e puo' tornare, e chi esagera fa irrompere il futuro.
## I comandi li chiede Player: prende(), para() e passo().
## Un oggetto vero toccato dal tempo si stacca dal mondo con la sua forma (_adotta) e da li' in poi cambia come gli altri.

const AREA := "tempo"
const DUN := {"n": "LA STANZA DEL TEMPO", "rows": [0], "boss": "", "rooms": 3, "mult": 1.0, "bio": 1, "amb": Color(0.17, 0.16, 0.2), "mw": 56, "mh": 24}
const STANZE := [Rect2i(3, 5, 18, 13), Rect2i(23, 5, 13, 13), Rect2i(38, 4, 15, 15)]
const VARCHI := [Rect2i(21, 10, 2, 3), Rect2i(36, 10, 2, 3)]
const PORTA := Rect2i(22, 10, 1, 3)
const BARATRO := Rect2i(28, 5, 4, 13)
const PONTE := Rect2i(28, 10, 4, 3)
const TOGLI_T := [0.22, 0.75, 1.4]      # a questi secondi scatta il primo, il secondo, il terzo anno tolto
const METTI_T := [0.0, 0.55, 1.15]      # tenendo premuto se ne caricano di piu'; si scaricano al rilascio
const MAX_MANO := 6
const RAGGIO := 125.0
const ZONA := 46.0                      # si mira a una cosa, ma cambia tutto cio' che le sta attorno (tre celle)
const TROPPO := 8.0                     # tanti scatti in poco tempo e il futuro irrompe
const FREDDO := Color(0.5, 0.82, 1.0)
const RUGGINE := Color(1.0, 0.55, 0.18)

## Ogni oggetto secondo il suo materiale: anni -> [oggetto del mondo, misura, tinta, sbarra la strada, scritta].
## Il legno torna assi e poi albero, o marcisce e va in cenere; la pianta coi secoli cresce; il ferro arrugginisce;
## la roccia non se ne accorge: non ha nemmeno anni da dare.
const COSE := {
	"barile": {-2: ["pino", 0.55, Color(1, 1, 1), true, "ALBERO"], -1: ["", 1.0, Color(0.5, 0.33, 0.18), false, "ASSI"], 0: ["barile", 1.0, Color(1, 1, 1), true, ""],
		1: ["barile", 0.92, Color(0.42, 0.5, 0.34), true, "MARCIO"], 2: ["cumulo_di_cenere", 0.6, Color(1, 1, 1), false, "CENERE"]},
	"cassa": {-2: ["quercia", 0.45, Color(1, 1, 1), true, "ALBERO"], -1: ["", 1.0, Color(0.56, 0.4, 0.23), false, "ASSI"], 0: ["cassa", 1.0, Color(1, 1, 1), true, ""],
		1: ["cassa", 0.92, Color(0.42, 0.48, 0.34), true, "MARCIA"], 2: ["cumulo_di_cenere", 0.6, Color(1, 1, 1), false, "CENERE"]},
	"pianta": {0: ["cespuglio", 0.7, Color(1, 1, 1), false, "GERMOGLIO"], 1: ["quercia", 0.55, Color(1, 1, 1), true, "ALBERO"],
		2: ["albero_secco", 0.6, Color(1, 1, 1), true, "ALBERO MORTO"], 3: ["ceppaia", 0.8, Color(1, 1, 1), false, "CEPPO"]},
	"ferro": {-1: ["armatura", 1.0, Color(1.5, 1.5, 1.6), true, "FERRO NUOVO"], 0: ["armatura", 1.0, Color(1, 1, 1), true, ""],
		1: ["armatura", 1.0, Color(1.3, 0.62, 0.36), true, "RUGGINE"], 2: ["-", 1.0, Color(0.36, 0.17, 0.08), false, "SI SBRICIOLA"]},
	# gli oggetti veri del gioco: "@" = la forma che aveva, "0" = non resta niente
	"legno": {-2: ["pino", 0.55, Color(1, 1, 1), true, ""], -1: ["", 1.0, Color(0.52, 0.36, 0.2), false, ""], 0: ["@", 1.0, Color(1, 1, 1), true, ""],
		1: ["@", 0.94, Color(0.42, 0.5, 0.34), true, ""], 2: ["cumulo_di_cenere", 0.6, Color(1, 1, 1), false, ""]},
	"metallo": {-1: ["@", 1.0, Color(1.5, 1.5, 1.6), true, ""], 0: ["@", 1.0, Color(1, 1, 1), true, ""],
		1: ["@", 1.0, Color(1.25, 0.6, 0.35), true, ""], 2: ["-", 1.0, Color(0.36, 0.17, 0.08), false, ""]},
	"albero": {-2: ["cespuglio", 0.35, Color(1, 1, 1), false, ""], -1: ["cespuglio", 0.9, Color(1, 1, 1), false, ""], 0: ["@", 1.0, Color(1, 1, 1), true, ""],
		1: ["albero_secco", 1.0, Color(1, 1, 1), true, ""], 2: ["ceppaia", 1.0, Color(1, 1, 1), false, ""]},
	"arbusto": {-1: ["cespuglio", 0.3, Color(1, 1, 1), false, ""], 0: ["@", 1.0, Color(1, 1, 1), false, ""], 1: ["quercia", 0.6, Color(1, 1, 1), true, ""],
		2: ["albero_secco", 0.7, Color(1, 1, 1), true, ""], 3: ["ceppaia", 0.8, Color(1, 1, 1), false, ""]},
	"paglia": {-1: ["cespuglio", 0.5, Color(1.3, 1.15, 0.6), false, ""], 0: ["@", 1.0, Color(1, 1, 1), true, ""], 1: ["@", 0.9, Color(0.4, 0.42, 0.3), true, ""],
		2: ["cumulo_di_cenere", 0.6, Color(1, 1, 1), false, ""]},
	"gelo": {0: ["@", 1.0, Color(1, 1, 1), true, ""], 1: ["@", 0.6, Color(0.9, 1.0, 1.1), true, ""], 2: ["0", 1.0, Color(1, 1, 1), false, ""]},
	"masso": {0: ["masso", 0.7, Color(1, 1, 1), true, ""]},
	# cio' che sembrava senza eta'. Quinta voce fra "!...": succede qualcosa (_destino)
	"pietra": {-2: ["@", 1.05, Color(3.4, 1.0, 0.25), true, "!lava"], -1: ["@", 1.15, Color(1.25, 1.22, 1.15), true, ""], 0: ["@", 1.0, Color(1, 1, 1), true, ""],
		1: ["@", 0.82, Color(0.62, 0.78, 0.5), true, ""], 2: ["~", 1.0, Color(0.4, 0.37, 0.33), false, ""]},
	"tomba": {-2: ["0", 1.0, Color(1, 1, 1), false, ""], -1: ["tomba_aperta", 0.8, Color(1, 1, 1), false, "!morto"], 0: ["@", 1.0, Color(1, 1, 1), true, ""],
		1: ["lapide_spezzata", 1.0, Color(0.7, 0.85, 0.6), false, ""], 2: ["teschi", 0.9, Color(1, 1, 1), false, ""]},
	"rovina": {-2: ["colonna_gotica", 0.8, Color(1.15, 1.12, 1.05), true, ""], -1: ["@", 1.2, Color(1.3, 1.26, 1.15), true, ""], 0: ["@", 1.0, Color(1, 1, 1), true, ""],
		1: ["@", 0.7, Color(0.6, 0.75, 0.5), true, ""], 2: ["~", 1.0, Color(0.4, 0.37, 0.33), false, ""]},
	"statua": {-1: ["masso", 0.8, Color(1.2, 1.18, 1.1), true, ""], 0: ["@", 1.0, Color(1, 1, 1), true, ""], 1: ["@", 0.9, Color(0.55, 0.72, 0.5), true, ""],
		2: ["~", 1.0, Color(0.5, 0.48, 0.44), false, ""]},
	"ossa": {-1: ["0", 1.0, Color(1, 1, 1), false, "!ossa"], 0: ["@", 1.0, Color(1, 1, 1), false, ""], 1: ["cumulo_di_cenere", 0.5, Color(1.3, 1.25, 1.1), false, ""]},
	"uova": {-1: ["0", 1.0, Color(1, 1, 1), false, ""], 0: ["@", 1.0, Color(1, 1, 1), false, ""], 1: ["@", 1.35, Color(1.3, 1.2, 0.9), false, ""], 2: ["0", 1.0, Color(1, 1, 1), false, "!uova"]},
	"funghi": {-1: ["@", 0.35, Color(1.2, 1.2, 1.2), false, ""], 0: ["@", 1.0, Color(1, 1, 1), false, ""], 1: ["@", 1.9, Color(1.1, 1.05, 1.0), false, ""], 2: ["0", 1.0, Color(1, 1, 1), false, ""]},
	# lo scontro col Debito (forge_debito_tempo.gd): che cosa succede lo decide lui
	"r_auto": {-1: ["@", 1.0, Color(1.7, 1.7, 1.8), false, ""], 0: ["@", 1.0, Color(1, 1, 1), true, ""], 1: ["-", 1.0, Color(0.36, 0.17, 0.08), false, ""]},
	"r_torre": {-1: ["@", 1.0, Color(1.7, 1.7, 1.8), false, ""], 0: ["@", 1.0, Color(1, 1, 1), true, ""], 1: ["-", 1.0, Color(0.36, 0.17, 0.08), false, ""]},
	"r_tele": {-1: ["@", 1.0, Color(1.7, 1.8, 2.1), true, ""], 0: ["@", 1.0, Color(1, 1, 1), true, ""], 1: ["-", 1.0, Color(0.36, 0.17, 0.08), false, ""]},
	"r_mano": {0: ["0", 1.0, Color(1, 1, 1), false, ""], 1: ["0", 1.0, Color(1, 1, 1), false, ""], 2: ["0", 1.0, Color(1, 1, 1), false, ""], 3: ["0", 1.0, Color(1, 1, 1), false, ""]},
	"r_cuore": {0: ["0", 1.0, Color(1, 1, 1), false, ""], 1: ["0", 1.0, Color(1, 1, 1), false, ""], 2: ["0", 1.0, Color(1, 1, 1), false, ""], 3: ["0", 1.0, Color(1, 1, 1), false, ""],
		4: ["0", 1.0, Color(1, 1, 1), false, ""], 5: ["0", 1.0, Color(1, 1, 1), false, ""], 6: ["0", 1.0, Color(1, 1, 1), false, ""]},
	# troppo grandi per staccarle dal mondo: cambiano dove sono (_ritocca). [altezza, tinta, quanto si storce]
	"casa": {-2: [1.0, Color(1.5, 1.42, 1.25), 0.0, false, ""], -1: [1.0, Color(1.25, 1.2, 1.1), 0.0, false, ""], 0: [1.0, Color(1, 1, 1), 0.0, false, ""],
		1: [0.97, Color(0.66, 0.7, 0.58), 0.12, false, ""], 2: [0.9, Color(0.4, 0.43, 0.36), 0.34, false, ""]},
	"campo": {-1: [0.3, Color(0.7, 1.15, 0.5), 0.0, false, ""], 0: [1.0, Color(1, 1, 1), 0.0, false, ""], 1: [0.8, Color(0.75, 0.55, 0.32), 0.1, false, ""],
		2: [0.12, Color(0.35, 0.28, 0.2), 0.05, false, ""]},
}
const GRANDE := 2.4      # celle: oltre questo raggio un pezzo del mondo non si stacca, si ritocca
## arredi dei sotterranei che hanno un destino loro
const TIPO_ARREDO := {"statua_velata": "statua", "busto_bendato": "statua", "angelo_sommerso": "statua", "ossario": "ossa", "teschi": "ossa",
	"uova_melma": "uova", "funghi_luce": "funghi", "paglia_marcia": "paglia", "ceppaia": "legno", "colonna_rotta": "rovina"}
## cose che servono al gioco: gli anni gli scivolano addosso, e si vede
const FUORI_DAL_TEMPO := ["chest", "lever", "key", "portal", "shrine", "altar", "bonfire", "bell", "arena_core", "elder", "qitem", "stairs_top"]
## pezzo del mondo -> materiale: tutto ha anni da dare
const TIPO_MONDO := {"tree": "albero", "bush": "arbusto", "veg": "arbusto", "hay": "paglia", "lamp": "metallo", "barrel": "legno", "crate": "legno",
	"fence": "legno", "scarecrow": "paglia", "sign": "legno", "woodpile": "legno", "log": "legno", "pyre": "legno", "cart": "legno", "thing": "legno",
	"grave": "tomba", "rock": "pietra", "ruin": "rovina", "house": "casa", "field": "campo"}
const PIETRA := ["gargoyle", "boss_gargoyle", "boss_cosa"]      # nemici senza eta'
const DISPOSTE := [["barile", 9, 7], ["barile", 10, 7], ["cassa", 9, 14], ["barile", 16, 9], ["cassa", 17, 14], ["pianta", 12, 11], ["ferro", 19, 6],
	["masso", 7, 16], ["masso", 15, 5], ["barile", 25, 7], ["pianta", 26, 14], ["cassa", 33, 6], ["masso", 34, 16],
	["barile", 41, 6], ["barile", 42, 6], ["cassa", 44, 16], ["pianta", 45, 11], ["ferro", 50, 7], ["ferro", 50, 15], ["masso", 40, 14]]

const Tutorial = preload("res://scripts/tutorial.gd")
static var ovunque := false             # menu debug: anche fuori dalla stanza
static var istanza: Tempo
static var prova_fermi := false      # solo per tempo_test.gd: gli scheletri non si muovono

var main
var sk: W3DSkin
var vista: Node3D
var nastri: ImmediateMesh
var n_porta: MeshInstance3D
var n_ponte: MeshInstance3D
var stanza := false           # la Stanza del tempo, o il gioco vero
var qui := ""                 # l'area in cui e' nata
var ingombri := {}            # nel mondo: id della cosa -> [riquadro, voce di gcols]
var cerca_t := 0.0
var mano := 0                 # anni che Kilgore porta addosso
var togli_t := -1.0
var metti_t := -1.0
var era_lt := false            # premuto gia' al fotogramma prima
var era_rt := false
var tolti := 0                # in questa presa
var scatto := 0               # quanti se ne sono caricati col destro
var preso                     # il bersaglio: Enemy, "porta", "ponte" o un cumulo (Dictionary)
var porta := 0
var ponte := 0
var cumuli: Array = []        # {p: Vector2, n: Node3D}
var cose: Array = []          # {tipo, c: Vector2i, p: Vector2, eta: int, n: MeshInstance3D}
var presa: Array = []         # che cosa e' cambiato a ogni scatto di questa presa: se si spezza torna com'era
var bimbi: Array = []         # {e: Enemy, t: float}
var squilibrio := 0.0
var para_fino := -1.0
var irruzioni := 0
var mago: Enemy
var mago_anni := 0
var mago_stato := ""
var mago_t := 0.0
var mago_cd := 4.0
var mago_hp := 0.0
var mago_mira := Vector2.ZERO
var mago_cumulo = null
var hp_prima := 0.0
var morto := false
var finita := false
var t := 0.0
var velato = null
var velo_n := -1
var scritte := {}
var zone := {}                # "mia", "mago" -> {n, m, forza, vuole, onda, p, verso}: la macchia dove l'immagine si altera
var grani: Array = []         # [da, a, t, durata, curva, colore, misura, Callable della meta o null]: la sabbia che viaggia
var semina := 0.0
const OSSO := Color(0.40, 0.33, 0.22)      # la sabbia: chiara quando si toglie, scura e rugginosa quando si mette
const TERRA := Color(0.24, 0.13, 0.06)


# ------------------------------------------------------------------ area
static func genera(m) -> void:
	m.dun = DUN
	m.carved.clear()
	m.area_look = {}
	var ps := load("res://scenes/aree/d1.tscn") as PackedScene      # stessa pietra delle cripte
	if ps != null:
		var r0 := ps.instantiate()
		for lk in r0.get_meta_list():
			if str(lk).begins_with("look_"):
				m.area_look[str(lk).substr(5)] = r0.get_meta(lk)
		r0.free()
	# piu' chiara delle cripte: qui si deve vedere che cosa cambia
	m.area_look.merge({"luce_ambiente": 0.85, "luce_ambiente_fwd": 0.24, "energia_torce": 3.4, "energia_stanze": 2.6, "luce_eroe": 1.7, "fog_densita": 0.004,
			"luce_stanze": Color(0.85, 0.78, 0.68), "colore_ambiente": Color(0.55, 0.53, 0.5), "colore_torce": Color(1.0, 0.7, 0.4)}, true)
	m.area_arredi_on = true
	m.area_arredi = []
	m.area_temi = [0, 0, 0]
	Game.MW = int(DUN["mw"])
	Game.MH = int(DUN["mh"])
	var n := Game.MW * Game.MH
	m.grid.resize(n)
	m.grid.fill(0)
	m.room_of.resize(n)
	m.room_of.fill(-1)
	m.biome.resize(n)
	m.biome.fill(DUN["bio"])
	for i in STANZE.size():
		var r: Rect2i = STANZE[i]
		m.rooms.append(r)
		m.themes.append(0)
		for c in _celle(r):
			m.grid[m.idx(c)] = 1
			m.room_of[m.idx(c)] = i
	for r: Rect2i in VARCHI:
		for c in _celle(r):
			m.grid[m.idx(c)] = 1
			m.carved.append(c)
	for c: Vector2i in [Vector2i(6, 4), Vector2i(12, 4), Vector2i(18, 4), Vector2i(25, 4), Vector2i(34, 4), Vector2i(41, 3), Vector2i(46, 3), Vector2i(50, 3)]:
		m.add_torch(c)
	m.exit_cell = Vector2i(5, 11)
	m.last_fire = {"area": AREA, "cell": Vector2i(6, 10)}


static func _celle(r: Rect2i) -> Array:
	var out: Array = []
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			out.append(Vector2i(x, y))
	return out


static func step(m, _dt: float) -> void:
	if m.state != "play" or not m.skin is W3DSkin:
		return
	if viva() and istanza.qui != str(m.area):
		istanza.queue_free()
		istanza = null
	if viva() or not (m.area == AREA or ovunque):
		return
	var v := Tempo.new()
	v.main = m
	v.sk = m.skin
	v.qui = str(m.area)
	v.stanza = m.area == AREA
	istanza = v
	m.add_child(v)


## dal menu debug
static func accendi(m) -> void:
	ovunque = not ovunque
	if not ovunque:
		m.say("IL TEMPO SI SPOSTA: NO")
		return
	step(m, 0.0)
	if not Story.has_chrono(m):
		m.say("IL TEMPO SI SPOSTA: SI', MA SOLO DOPO AVER RACCOLTO L'APPARECCHIO")
		return
	Tutorial.tempo_da_capo(m)      # le lezioni spiegano i comandi una alla volta (tutorial.gd)
	m.say("IL TEMPO SI SPOSTA: SI'")


static func viva() -> bool:
	return istanza != null and is_instance_valid(istanza) and not istanza.is_queued_for_deletion()


## fuori dalla stanza il potere arriva dall'apparecchio: finche' non lo si e' raccolto i comandi restano quelli di sempre
static func _attiva(m) -> bool:
	return viva() and istanza.qui == str(m.area) and (istanza.stanza or (ovunque and Story.has_chrono(m) and m.side_road == null and not m.side_scroll_active and m.ufo == null
			and m.player.veh.is_empty() and m.player.zmode != 2 and not Cargo.holding(m)))


# ------------------------------------------------------------------ cosa cambia nei comandi (player.gd)
static func _fermo() -> bool:
	return Input.get_vector("move_left", "move_right", "move_up", "move_down").length() < 0.3


## i comandi che qui hanno un altro significato
static func prende(m, a: String) -> bool:
	if not _attiva(m):
		return false
	return a == "heavy" or a == "parry" or (a == "dash" and _fermo())


## B da fermo para, B con una direzione schiva
static func para(m) -> bool:
	if not _attiva(m) or m.inv_open:
		return false
	# chi preme mentre il proprio colpo sta finendo para appena finito, invece di perdere la pressione
	if Input.is_action_just_pressed("dash") and _fermo():
		istanza.para_fino = istanza.t + 0.5
	return istanza.t < istanza.para_fino


## mentre muove gli anni il fuoco automatico non deve interrompere la presa
static func occupato(m) -> bool:
	return _attiva(m) and (Input.is_action_pressed("parry") or Input.is_action_pressed("heavy") or istanza.t < istanza.para_fino)


## chi porta anni non suoi invecchia: passo piu' lento, e ancora di piu' mentre li muove
static func passo(m) -> float:
	if not _attiva(m):
		return 1.0
	var k := 1.0 - 0.07 * istanza.mano
	if istanza.togli_t >= 0.0:
		k *= 0.55
	elif istanza.metti_t >= 0.0:
		k *= 0.75
	return k


static func obiettivo(m) -> String:
	if not _attiva(m) or not istanza.stanza:
		return ""
	var pad: bool = m.use_pad
	return "TIENI %s: TOGLI ANNI   TIENI %s E LASCIA: METTILI   %s DA FERMO: PARA" % (["LT", "RT", "B"] if pad else
			[Keybinds.key_text("parry"), Keybinds.key_text("heavy") + " / CLICK DX", Keybinds.key_text("dash")])


# ------------------------------------------------------------------ messa in scena
func _ready() -> void:
	process_priority = 50
	vista = Node3D.new()
	vista.name = "Tempo"
	sk.vp.add_child(vista)
	if stanza:
		_mesh(_disegna_baratro())
	n_porta = _mesh(null)
	n_ponte = _mesh(null)
	nastri = ImmediateMesh.new()
	var mi := MeshInstance3D.new()
	mi.mesh = nastri
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.vertex_color_use_as_albedo = true
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	mt.no_depth_test = sk.world_on      # sui prati in pendenza il cerchio non deve sparire sotto l'erba
	mi.material_override = mt
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-50, -50, -50), Vector3(1200, 150, 900))
	vista.add_child(mi)
	if stanza:
		riparti()
	else:
		for c: Dictionary in _ricordi():      # si torna in un posto gia' cambiato: e' rimasto com'era
			c["n"] = _mesh(null)
			cose.append(c)
			_rifai_cosa(c)
	hp_prima = main.player.hp


func _exit_tree() -> void:
	if not stanza and is_instance_valid(main):
		for c: Dictionary in cose:
			_libera(c)
	_via_velo()
	if is_instance_valid(vista):
		vista.queue_free()


func _mesh(b: W3DBuilder) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.material_override = sk.mat
	mi.extra_cull_margin = 60.0      # la quota del terreno la mette lo shader
	if b != null:
		mi.mesh = b.mesh()
	vista.add_child(mi)
	return mi


## le cose cambiate di quest'area: durano finche' dura la partita aperta
func _ricordi() -> Array:
	var tutti: Dictionary = main.get_meta("tempo_ricordi", {})
	main.set_meta("tempo_ricordi", tutti)
	if not tutti.has(qui):
		tutti[qui] = []
	return tutti[qui]


## tutto da capo (all'ingresso e dopo ogni morte)
func riparti() -> void:
	for e in main.enemies.duplicate():
		main.enemies.erase(e)
		e.queue_free()
	for b in bimbi:
		b["n"].queue_free()
		b["o"].free()
	for c in cumuli:
		c["n"].queue_free()
	for c in cose:
		c["n"].queue_free()
		_libera(c)
	bimbi.clear()
	cumuli.clear()
	cose.clear()
	for d: Array in DISPOSTE:
		var c := {"tipo": d[0], "c": Vector2i(d[1], d[2]), "p": main.cell_pos(Vector2i(d[1], d[2])), "eta": 0, "n": _mesh(null)}
		cose.append(c)
		_rifai_cosa(c)
	grani.clear()
	mano = 0
	squilibrio = 0.0
	togli_t = -1.0
	metti_t = -1.0
	preso = null
	mago_anni = 0
	mago_stato = ""
	mago_cd = 4.0
	finita = false
	porta = 0
	ponte = 0
	for c: Vector2i in _celle(BARATRO):
		main.block[c] = true
	_rifai_porta()
	_rifai_ponte()
	for c: Vector2i in [Vector2i(14, 7), Vector2i(17, 11), Vector2i(14, 15), Vector2i(18, 15), Vector2i(34, 8), Vector2i(34, 14), Vector2i(43, 7), Vector2i(43, 15)]:
		_scheletro(main.cell_pos(c))
	mago = main.spawn_enemy("frost_mage", main.cell_pos(Vector2i(48, 11)), 0.9, false, Color.WHITE)
	mago.shield_state = 0
	mago.nm = "CHI RUBA GLI ANNI"
	mago.set_meta("eta", 0)
	mago.set_meta("spd0", mago.base_speed)
	hp_prima = main.player.hp


func _scheletro(p: Vector2) -> Enemy:
	var e: Enemy = main.spawn_enemy("skeleton", p, 1.0, false, Color.WHITE)
	e.armed = false
	e.set_meta("eta", 0)
	e.set_meta("hp0", e.max_hp)
	e.set_meta("spd0", e.base_speed)
	e.set_meta("dmg0", e.dmg)
	return e


# ------------------------------------------------------------------ ogni fotogramma
func _process(dt: float) -> void:
	if not is_instance_valid(sk):
		return
	vista.visible = str(main.area) == qui
	if str(main.area) != qui:
		return
	var pl: Player = main.player
	if main.state == "dying":
		morto = true
	if main.state != "play":
		return
	if morto:
		morto = false
		if stanza:
			riparti()
		else:
			mano = 0
			togli_t = -1.0
			metti_t = -1.0
			squilibrio = 0.0
	t += dt
	squilibrio = maxf(0.0, squilibrio - 0.22 * dt)
	if prova_fermi:
		for e: Enemy in main.enemies:
			if e != mago:
				e.set_process(false)
	cerca_t -= dt
	if _attiva(main):
		_comandi(dt, pl)
	else:
		togli_t = -1.0
		metti_t = -1.0
	_bimbi(dt)
	_soldati(dt)
	_mago(dt)
	_vecchiaia()
	_nastri()
	hp_prima = pl.hp
	for q in scritte.values():
		main.popup(q[0], q[1], q[2])
	scritte.clear()
	if stanza and not finita and main.enemies.is_empty():
		finita = true
		main.say("STANZA FINITA: %s" % ("IL FUTURO NON E' MAI ENTRATO" if irruzioni == 0 else "IL FUTURO E' ENTRATO %d VOLTE" % irruzioni))
	if finita and cumuli.size() > 0 and not main.enemies.is_empty():
		finita = false


func _comandi(dt: float, pl: Player) -> void:
	var libero: bool = not main.inv_open and pl.dash_t <= 0.0 and pl.atk_t <= 0.0 and pl.drink_t <= 0.0
	var lt: bool = libero and Input.is_action_pressed("parry")
	var rt: bool = libero and Input.is_action_pressed("heavy")
	# ---- sinistro: toglie
	if lt and metti_t < 0.0:
		if togli_t < 0.0:
			if not era_lt:
				preso = _bersaglio(-1)
				if mano >= MAX_MANO:
					main.say("NON PUOI PORTARE ALTRI ANNI")
				elif preso == null:
					main.snd("page")
				else:
					togli_t = 0.0
					tolti = 0
					presa.clear()
					main.snd("time_suck")
		else:
			if pl.hp < hp_prima - 0.5:      # colpito: la presa si spezza e gli anni tornano da dove venivano
				_spezza()
			elif not _vale(preso, -1) or tolti >= TOGLI_T.size() or mano >= MAX_MANO:
				if tolti == 0:
					togli_t = -1.0
				else:
					togli_t = minf(togli_t + dt, 99.0)
					if tolti >= TOGLI_T.size() or mano >= MAX_MANO or not _vale(preso, -1):
						togli_t = -1.0
			else:
				togli_t += dt
				_guarda(pl)
				for e: Enemy in main.enemies:
					if e.position.distance_to(_dove(preso)) < ZONA:
						e.slow_t = 0.15
				if togli_t >= float(TOGLI_T[tolti]):
					tolti += 1
					mano += 1
					presa.append(_zona(_dove(preso), -1))
					Consigli.fatto(main, "tempo_togli" if tolti == 1 else "tempo_lungo")
					if preso is Dictionary:
						Consigli.fatto(main, "tempo_cose")
					_batti(0.25 + 0.2 * tolti)
					_onda("mia")
					main.snd("soul")
	else:
		togli_t = -1.0
	# ---- destro: carica, e al rilascio mette
	if rt and togli_t < 0.0:
		if metti_t < 0.0:
			cerca_t = 0.0
			if not era_rt:
				if mano <= 0:
					main.say("NON HAI ANNI DA METTERE: PRIMA TOGLILI")
				else:
					metti_t = 0.0
					scatto = 1
					_batti(0.25)
					main.snd("soul")
		else:
			metti_t += dt
			if cerca_t <= 0.0 or not _vale(preso, 1):      # scorrere tutti gli oggetti del mondo costa: qualche volta al secondo
				cerca_t = 0.12
				preso = _bersaglio(1)
			if preso != null:
				_guarda(pl)
			if scatto < METTI_T.size() and scatto < mano and metti_t >= float(METTI_T[scatto]):
				scatto += 1
				_batti(0.25 + 0.2 * scatto)
				main.snd("soul")
	elif metti_t >= 0.0:
		metti_t = -1.0
		if libero and togli_t < 0.0:
			var b = _bersaglio(1)
			if b == null:
				main.snd("page")      # niente a tiro: gli anni restano in mano
			else:
				_scarica(b, mini(scatto, mano))
		scatto = 0
	era_lt = Input.is_action_pressed("parry")
	era_rt = Input.is_action_pressed("heavy")


func _guarda(pl: Player) -> void:
	if not main.manual_aim() and preso != null:
		var v: Vector2 = _dove(preso) - pl.position
		if v.length() > 1.0:
			pl.face = v.normalized()


## piu' scatti insieme sulla stessa cosa: si legge solo l'ultimo
func _scrivi(p: Vector2, testo: String, c: Color) -> void:
	scritte[Vector2i(p)] = [p, testo, c]


func _batti(forza: float) -> void:
	if main.use_pad:
		for id in Input.get_connected_joypads():
			Input.start_joy_vibration(id, forza, forza * 0.7, 0.12)


func _spezza() -> void:
	Consigli.fatto(main, "tempo_spezzato")
	togli_t = -1.0
	mano -= tolti
	for giro: Array in presa:
		for b in giro:
			if _vale(b, 1):
				_sposta(b, 1)
	presa.clear()
	_soffio(main.player.position, _dove(preso), 26, OSSO)
	_onda("mia")
	main.popup(main.player.position + Vector2(0, -22), "SPEZZATO", RUGGINE)
	main.snd("rottura_pietra")
	tolti = 0


func _scarica(b, quanti: int) -> void:
	var messi := 0
	var da: Vector2 = main.player.position
	var a := _dove(b)
	for i in quanti:
		if _zona(a, 1).is_empty():      # non c'e' piu' niente che possa invecchiare: gli anni restano in mano
			break
		mano -= 1
		messi += 1
	if messi > 0:
		Consigli.fatto(main, "tempo_metti")
		if b is Dictionary:
			Consigli.fatto(main, "tempo_cose")
		_soffio(da, a, 18 + 14 * messi, TERRA)
		_mostra("mia", a, 1.0)
		_onda("mia")
		main.shake(1.5 + messi)
		main.snd("zap")


# ------------------------------------------------------------------ bersagli
func _dove(b, da := Vector2.INF) -> Vector2:
	if b is Enemy:
		return (b as Enemy).position if is_instance_valid(b) else main.player.position
	if b is Dictionary:
		if b.has("largo"):      # una casa, un campo: il punto piu' vicino, non il centro
			var qua: Vector2 = main.player.position if da == Vector2.INF else da
			return b["p"] + (qua - b["p"]).limit_length(maxf(0.0, minf(float(b["largo"]), qua.distance_to(b["p"]) - 2.0)))
		return b["p"]
	if b is String:
		var r: Rect2i = PORTA if b == "porta" else PONTE
		var p: Vector2 = (main.player.position if da == Vector2.INF else da) / 16.0
		return Vector2(clampf(p.x, r.position.x + 0.3, r.end.x - 0.3), clampf(p.y, r.position.y + 0.4, r.end.y - 0.4)) * 16.0
	return main.player.position


## la cosa puo' ancora ringiovanire (-1) o invecchiare (+1)?
func _vale(b, verso: int) -> bool:
	if b == null or (b is Object and not is_instance_valid(b)):
		return false
	if b is Enemy:
		var e := b as Enemy
		if e.dying or not main.enemies.has(e):
			return false
		if e == mago:
			return verso > 0 or int(e.get_meta("eta")) > -3
		if e.col != null or e.ai == "part" or e.shield_state == 1 or e.kind in PIETRA or e == NightDebt.eco or e.has_meta("rialza") or e.has_meta("ora_ferma"):
			return false
		if _grande(e):
			return absi(int(e.get_meta("eta", 0)) + verso) <= 3
		return true
	if b is Dictionary:
		if b.has("tipo"):
			if verso < 0 and b.has("solo_piu"):
				return false
			return (COSE[b["tipo"]] as Dictionary).has(int(b["eta"]) + verso)
		return verso < 0 and cumuli.has(b)
	if b == "porta":
		return porta < 2 and (verso > 0 or porta > -1)
	return ponte > -2 if verso < 0 else ponte < 0


func _bersaglio(verso: int):
	var pl: Player = main.player
	if pl.lock != null and is_instance_valid(pl.lock) and _vale(pl.lock, verso) and pl.lock.position.distance_to(pl.position) < RAGGIO * 1.3:
		return pl.lock
	var tutti: Array = main.enemies.duplicate()
	tutti.append_array(cumuli)
	tutti.append_array(cose)
	tutti.append_array(["porta", "ponte"] if stanza else _naturali(pl.position, RAGGIO))
	var meglio = null
	var voto := INF
	for b in tutti:
		if not _vale(b, verso):
			continue
		var v := _dove(b) - pl.position
		var d := v.length()
		if d > RAGGIO or not _si_vede(pl.position, b):
			continue
		var ang := absf(angle_difference(pl.face.angle(), v.angle())) if d > 4.0 else 0.0
		if ang > 1.4 and d > 30.0:
			continue
		var x := d * (1.0 + ang)
		if not b is Enemy:      # barili e mucchi d'ossa non rubano la mira a chi e' in piedi
			x += 90.0
		if x < voto:
			voto = x
			meglio = b
	return meglio


func _grande(e: Enemy) -> bool:
	return e.is_boss or e.champ


## gli oggetti veri che il tempo non ha ancora toccato: [{tipo, p, eta, orig}]. Restano nel mondo finche' non cambiano
func _naturali(p: Vector2, raggio: float) -> Array:
	var out: Array = []
	if sk.world_on:
		for v: Dictionary in sk.pezzi_vicini(p, raggio, ["legno", "molle", "metallo", "pietra"], true):
			if not TIPO_MONDO.has(v["kind"]):
				continue
			var tipo: String = TIPO_MONDO[v["kind"]]
			if bool(v["porte"]) or tipo in ["casa", "campo"] or float(v["r"]) > GRANDE:
				if not tipo in ["casa", "campo"]:
					tipo = "casa"
				var largo := float(v["r"]) * 16.0
				if (v["px"] as Vector2).distance_to(p) <= raggio + largo and not cose.any(func(c: Dictionary) -> bool: return c.has("rit") and c["rit"]["p"] == v["p"]):
					out.append({"tipo": tipo, "p": v["px"], "eta": 0, "largo": largo, "orig": ["grande", v]})
			elif (v["px"] as Vector2).distance_to(p) <= raggio:
				out.append({"tipo": tipo, "p": v["px"], "eta": 0, "orig": ["mondo", v]})
		return out
	for q: Prop in main.props:
		if is_instance_valid(q) and q.breakable and q.position.distance_to(p) <= raggio:
			out.append({"tipo": "legno", "p": q.position, "eta": 0, "orig": ["prop", q]})
	for k: Vector2i in StanzaViva.pezzi:
		var d: Dictionary = StanzaViva.pezzi[k]
		if d.has("prop"):
			continue
		var px: Vector2 = (d["pieces"][0]["p"] as Vector2) * 16.0
		if px.distance_to(p) <= raggio:
			var tipo := "gelo" if d["gelo"] else str(TIPO_ARREDO.get(d["pieces"][0]["kind"], {"metallo": "metallo", "pietra": "pietra"}.get(d["mat"], "legno")))
			out.append({"tipo": tipo, "p": px, "eta": 0, "orig": ["arredo", k]})
	return out


## stacca un oggetto dal mondo tenendone la forma; falso se non si puo' (allora non cambia)
func _adotta(c: Dictionary) -> bool:
	var chi: Array = c["orig"]
	var b := W3DBuilder.new()
	var broken: Dictionary = main.persist["broken"]
	match str(chi[0]):
		"grande":
			var g: Dictionary = chi[1]
			var o2 = (sk.chunks.get(g["chunk"], {}) as Dictionary).get("o")
			var q2 := _pezzo_di(g)
			if o2 == null or q2.is_empty():
				return false
			c["rit"] = {"chunk": g["chunk"], "kind": g["kind"], "p": g["p"], "v": o2.v.slice(int(q2["v0"]), int(q2["v1"])), "col": o2.c.slice(int(q2["v0"]), int(q2["v1"]))}
		"mondo":
			var v: Dictionary = chi[1]
			var ch: Dictionary = sk.chunks.get(v["chunk"], {})
			var o = ch.get("o")
			if o == null:
				return false
			for q: Dictionary in ch["pieces"]:
				if str(q["kind"]) == str(v["kind"]) and (q["p"] as Vector2).distance_to(v["p"]) < 0.01:
					var v0 := int(q["v0"])
					var v1 := mini(int(q["v1"]), (o as W3DBuilder).v.size())
					b.v = o.v.slice(v0, v1)
					b.c = o.c.slice(v0, v1)
					if o.tagged:
						b.mt = o.mats().slice(v0 * 4, v1 * 4)
						b.tagged = true
			if b.v.size() < 9:
				return false
			var off := Vector3(sk.world_off.x, 0.0, sk.world_off.y)
			for i in b.v.size():
				b.v[i] += off
			broken[sk._world_prop_key(v["p"])] = true
			sk.ed_hide_keys[Vector2i(roundi(v["p"].x * 100.0), roundi(v["p"].y * 100.0))] = true
			sk._queue_cut(v["chunk"], v["kind"], v["p"])
		"prop":
			var p: Prop = chi[1]
			if not is_instance_valid(p):
				return false
			var forma := StanzaViva._forma(sk, p)
			if forma == null:
				return false
			b = forma
			main.props.erase(p)
			main.block.erase(p.cell)
			broken[main.key(p.cell)] = true
			p.queue_free()
		"arredo":
			var d: Dictionary = StanzaViva.pezzi.get(chi[1], {})
			if d.is_empty():
				return false
			b = d["o"]
			broken[StanzaViva._chiave(main, d["pieces"][0]["p"])] = true
			StanzaViva.pezzi.erase(chi[1])
			if is_instance_valid(d["n"]):
				(d["n"] as Node3D).queue_free()
			for cella: Vector2i in d["celle"]:
				main.block.erase(cella)
				sk.decor_cells.erase(cella)
	c.erase("orig")
	c["forma"] = b
	c["c"] = Vector2i(((c["p"] as Vector2) / 16.0).floor())
	c["n"] = _mesh(null)
	cose.append(c)
	_ricordi().append(c)
	return true


func _si_vede(da: Vector2, b) -> bool:
	if sk.world_on:
		return true
	var a := _dove(b)
	var passi := int(da.distance_to(a) / 6.0)
	for i in range(1, passi):
		var c := Vector2i((da.lerp(a, float(i) / passi) / 16.0).floor())
		if not main.is_floor(c) or (porta < 2 and PORTA.has_point(c) and not (b is String and b == "porta")):
			return false
	return true


# ------------------------------------------------------------------ un anno in piu' o in meno
## tutto cio' che sta attorno al punto, ognuno a modo suo; ritorna chi e' cambiato. Lo stregone resta fuori dai suoi colpi
func _zona(p: Vector2, verso: int, tranne = null) -> Array:
	var tutti: Array = main.enemies.duplicate()
	tutti.append_array(cumuli)
	tutti.append_array(cose)
	tutti.append_array(["porta", "ponte"] if stanza else _naturali(p, ZONA))
	var fatti: Array = []
	for b in tutti:
		if b is Object and b == tranne:
			continue
		if _dove(b, p).distance_to(p) <= ZONA and _vale(b, verso):
			fatti.append(b)
	if fatti.size() > 24:      # i piu' vicini: un bosco intero in un colpo bloccherebbe il gioco
		fatti.sort_custom(func(x, y): return _dove(x, p).distance_to(p) < _dove(y, p).distance_to(p))
		fatti.resize(24)
	fatti = fatti.filter(func(b): return not (b is Dictionary and b.has("orig")) or _adotta(b))
	for b in fatti:
		_sposta(b, verso)
	if not fatti.is_empty():
		squilibrio += 1.0
		if squilibrio >= TROPPO:
			_irrompe()
	_fuori_dal_tempo(p)
	return fatti


## forzieri, leve, portali, falo': non hanno eta', e quando gli anni li toccano lo dicono
func _fuori_dal_tempo(p: Vector2) -> void:
	for q: Prop in main.props:
		if is_instance_valid(q) and q.kind in FUORI_DAL_TEMPO and q.position.distance_to(p) <= ZONA and t - float(q.get_meta("fuori_t", -9.0)) > 1.5:
			q.set_meta("fuori_t", t)
			main.burst(q.position, Color(0.62, 0.45, 0.95), 14, 46.0, 0.5)
			_scrivi(q.position, "FUORI DAL TEMPO", Color(0.72, 0.6, 1.0))


func _pezzo_di(g: Dictionary) -> Dictionary:
	for q: Dictionary in (sk.chunks.get(g["chunk"], {}) as Dictionary).get("pieces", []):
		if str(q["kind"]) == str(g["kind"]) and (q["p"] as Vector2).distance_to(g["p"]) < 0.01:
			return q
	return {}


## case, campi, grandi rovine: restano dove sono (porte comprese) e cambiano li'. Col tempo si scoloriscono, calano e si storcono
func _ritocca(c: Dictionary) -> void:
	var g: Dictionary = c["rit"]
	var q := _pezzo_di(g)
	var ch: Dictionary = sk.chunks.get(g["chunk"], {})
	var vv: PackedVector3Array = g["v"]
	if q.is_empty() or int(q["v1"]) - int(q["v0"]) != vv.size():      # il blocco non c'e' ancora (o e' cambiato): si rivedra' al prossimo giro
		return
	var o: W3DBuilder = ch["o"]
	var s: Array = COSE[c["tipo"]][c["eta"]]
	W3DVivo._rimetti_blocco(sk, ch)
	var cen: Vector2 = g["p"]
	var base := INF
	for i in range(0, vv.size(), 5):
		base = minf(base, vv[i].y)
	var da := int(q["v0"])
	var tinta: Color = s[1]
	var col: PackedColorArray = g["col"]
	var alto := float(s[0])
	var storto := float(s[2])
	for i in vv.size():
		var v := vv[i]
		var h := maxf(0.0, v.y - base)
		v.y = base + h * alto
		if storto > 0.0:      # uguale per i vertici nello stesso punto: niente crepe fra le facce
			v.x += storto * h * 0.3 * sin(cen.x + v.z * 0.7)
			v.z += storto * h * 0.22 * sin(cen.y + v.x * 0.8)
			v.y -= storto * h * 0.35 * (0.5 + 0.5 * sin(v.x * 1.3 + v.z * 0.9))
		o.v[da + i] = v
		o.c[da + i] = Color(col[i].r * tinta.r, col[i].g * tinta.g, col[i].b * tinta.b, col[i].a)
	(ch["omi"] as MeshInstance3D).mesh = o.mesh()
	W3DVivo.riapplica(sk, g["chunk"])


## certi anni svegliano qualcosa: il morto di quella tomba non e' ancora morto, le uova si schiudono, la roccia e' ancora fusa
func _destino(c: Dictionary, che: String) -> void:
	var p: Vector2 = c["p"]
	if che == "!lava":
		Incendio.accendi(main, p, 34.0, 1.0)
		if main.player.position.distance_to(p) < 30.0:
			main.player.hurt(main.player.max_hp * 0.08, p)
		return
	if c.has("svegliato") or main.enemies.size() > 60:      # una volta sola: una tomba non e' una miniera di anime
		return
	c["svegliato"] = true
	var chi: String = {"!morto": "zombie", "!ossa": "skeleton", "!uova": "spider"}[che]
	var dove: Vector2 = main.safe_spot(p) if sk.world_on else main.cell_pos(main.free_near(Vector2i((p / 16.0).floor())))
	main.spawn_enemy(chi, dove, 1.0, false, Color.WHITE)


func _sposta(b, verso: int) -> void:
	if b is String:
		if b == "porta":
			_porta(verso)
		else:
			_ponte(verso)
	elif b is Dictionary and b.has("tipo"):
		_cosa(b, verso)
	elif b is Dictionary:
		_rialza(b)
	elif b is Enemy and is_instance_valid(b):
		if b == mago:
			_eta_mago(verso)
		else:
			_eta(b as Enemy, verso)


func _cosa(c: Dictionary, verso: int) -> void:
	c["eta"] = int(c["eta"]) + verso
	var s: Array = COSE[c["tipo"]][c["eta"]]
	_rifai_cosa(c)
	if str(s[4]).begins_with("!"):
		_destino(c, str(s[4]))
	if c.has("cb"):
		(c["cb"] as Callable).call(c, verso)
	var p: Vector2 = _dove(c)
	main.burst(p, FREDDO if verso < 0 else Color(0.4, 0.32, 0.22), 10, 32.0, 0.4)
	main.snd("rottura_pietra" if c["tipo"] in ["pietra", "tomba", "rovina", "statua"] else "rottura_metallo" if c["tipo"] == "ferro" or c["tipo"] == "metallo" else ("rottura_legno" if verso > 0 else "urto_legno"))
	if bool(s[3]):      # e' cresciuto qualcosa: chi ci stava sopra si ritrova accanto
		for n: Node2D in main.enemies + [main.player]:
			if n.position.distance_to(p) < 13.0:
				n.position = main.safe_spot(n.position) if sk.world_on else main.cell_pos(main.free_near(Vector2i((n.position / 16.0).floor())))


## la strada sbarrata: nel mondo un riquadro fra gli ingombri, dentro la cella
func _sbarra(c: Dictionary, misura: float) -> void:
	if not sk.world_on:
		main.block[c["c"]] = true
		return
	var p: Vector2 = c["p"] / 16.0
	var k := Vector2i(floori(p.x / 8.0), floori(p.y / 8.0))
	var voce := [p, Vector2.ONE * 0.38 * clampf(misura, 0.6, 1.2)]
	if not sk.gcols.has(k):
		sk.gcols[k] = []
	(sk.gcols[k] as Array).append(voce)
	c["urto"] = [k, voce]


func _libera(c: Dictionary) -> void:
	if c.has("urto"):
		var u: Array = c["urto"]
		if is_instance_valid(sk) and sk.gcols.has(u[0]):
			(sk.gcols[u[0]] as Array).erase(u[1])
		c.erase("urto")
	elif str(main.area) == qui and not sk.world_on:
		main.block.erase(c["c"])


func _rifai_cosa(c: Dictionary) -> void:
	if c.has("rit"):
		_ritocca(c)
		return
	var s: Array = COSE[c["tipo"]][c["eta"]]
	_libera(c)
	if bool(s[3]):
		_sbarra(c, float(s[1]) if str(s[0]) != "@" else 1.0)
	var b := W3DBuilder.new()
	var r := RandomNumberGenerator.new()
	r.seed = hash(c["c"])
	b.rn.seed = r.seed
	var q := Vector3(c["p"].x / 16.0, 0.02, c["p"].y / 16.0)
	if str(s[0]) == "0":
		c["n"].mesh = null
		return
	if str(s[0]) == "@":
		var o: W3DBuilder = c["forma"]
		var tinta: Color = s[2]
		var k := float(s[1])
		b.v = o.v.duplicate()
		b.c = o.c.duplicate()
		b.mt = o.mats().duplicate() if o.tagged else PackedFloat32Array()
		b.tagged = o.tagged
		if k != 1.0 or tinta != Color(1, 1, 1):
			for i in b.v.size():
				b.v[i] = Vector3(q.x + (b.v[i].x - q.x) * k, b.v[i].y * k, q.z + (b.v[i].z - q.z) * k)
				b.c[i] = Color(b.c[i].r * tinta.r, b.c[i].g * tinta.g, b.c[i].b * tinta.b, b.c[i].a)
	elif str(s[0]) == "~":      # ghiaia e sabbia: cio' che resta di una pietra
		for i in 16:
			var gr := r.randf_range(0.05, 0.16)
			b.box(Transform3D(Basis.from_euler(Vector3(r.randf() * 3.0, r.randf() * 3.0, r.randf())), q + Vector3(r.randfn(0.0, 0.26), gr * 0.3, r.randfn(0.0, 0.26))), Vector3(gr * 1.5, gr, gr * 1.2), (s[2] as Color).darkened(r.randf() * 0.3), 0.1, 8)
	elif str(s[0]) in ["", "-"]:
		for i in 6:      # assi ammucchiate, o scaglie di ferro
			var a := (0.25 if s[0] == "" else 2.4) * i + r.randf() * 0.3
			var mis := Vector3(0.95, 0.07, 0.17) if s[0] == "" else Vector3(0.24, 0.05, 0.14)
			b.box(Transform3D(Basis(Vector3.UP, a), q + Vector3(r.randf_range(-0.16, 0.16), 0.05 + 0.05 * (i / 2), r.randf_range(-0.22, 0.22))), mis, (s[2] as Color).darkened(0.1 * (i % 3)), 0.08, 8)
	else:
		OggettiScene.assicura(str(s[0]))
		OggettiScene.metti(b, str(s[0]), Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * float(s[1])), q), Vector2(q.x, q.z), r, [], [], false, s[2])
	c["n"].mesh = b.mesh()


const ETA := {      # vita, passo, danno, figura
	-2: [1.7, 1.35, 1.5, "guardia", "TORNA SOLDATO"], -1: [1.1, 1.0, 1.0, "zombi", "RICORDA LA CARNE"], 0: [1.0, 1.0, 1.0, "", "OSSA"],
	1: [1.0, 0.5, 0.9, "", "SCRICCHIOLA"], 2: [0.5, 0.45, 0.5, "", "PERDE IL BRACCIO"],
}


## chi e' vivo: da giovane e' svelto e fragile, da vecchio lento e stanco
const VIVI := {
	-2: [0.55, 1.25, 0.55, 0.66, "CUCCIOLO"], -1: [0.9, 1.15, 0.85, 0.86, "RINGIOVANISCE"], 0: [1.0, 1.0, 1.0, 1.0, "COM'ERA"],
	1: [0.8, 0.6, 0.85, 0.97, "INVECCHIA"], 2: [0.5, 0.42, 0.5, 0.9, "DECREPITO"],
}


func _eta(e: Enemy, verso: int) -> void:
	if e.has_meta("esattore"):
		(e.get_meta("esattore") as Object).call("anni", verso)
		return
	if not e.has_meta("eta"):      # la prima volta: com'era
		e.set_meta("eta", 0)
		e.set_meta("hp0", e.max_hp)
		e.set_meta("spd0", e.base_speed)
		e.set_meta("dmg0", e.dmg)
	if not e.has_meta("scl0"):
		e.set_meta("scl0", e.scl)
	e.awake = true
	e.set_process(true)
	if _grande(e):
		_eta_grande(e, verso)
		return
	var ossa: bool = e.kind in ["skeleton", "skel_archer"]
	var n := int(e.get_meta("eta")) + verso
	var p := e.position
	if n >= 3:
		_polvere(e)
		return
	if n <= -3:
		_bambino(e)
		return
	e.set_meta("eta", n)
	var s: Array = ETA[n] if ossa else VIVI[n]
	var quota := e.hp / e.max_hp
	e.max_hp = float(e.get_meta("hp0")) * float(s[0])
	e.hp = maxf(1.0, e.max_hp * quota)
	e.base_speed = float(e.get_meta("spd0")) * float(s[1])
	e.dmg = float(e.get_meta("dmg0")) * float(s[2])
	e.awake = true
	e.set_process(true)
	e.tel = 0.0
	e.lunge = 0.0
	if verso < 0 and n == -1:      # non sa piu' dov'e': resta aperto ai colpi
		e.recover_t = 2.2
	else:
		e.recover_t = maxf(e.recover_t, 0.35)
	if e.has_meta("figura"):
		e.remove_meta("figura")
	if not ossa:
		e.scl = float(e.get_meta("scl0")) * float(s[3])
	elif str(s[3]) != "":
		e.set_meta("figura", s[3])
	sk._drop_dyn(e.get_instance_id())
	_scrivi(p + Vector2(0, -26), str(s[4]), FREDDO if verso < 0 else RUGGINE)
	main.burst(p, FREDDO if verso < 0 else Color(0.62, 0.5, 0.36), 12, 40.0, 0.4)
	main.snd("corda_cigola" if verso > 0 else "time_open")


## campioni e boss: gli anni li toccano appena, e mai fino in fondo. Ringiovanirli da' anni a noi e forza a loro
func _eta_grande(e: Enemy, verso: int) -> void:
	var n := int(e.get_meta("eta")) + verso
	e.set_meta("eta", n)
	e.base_speed = float(e.get_meta("spd0")) * pow(0.88, n)
	var parte := 0.035 if e.is_boss else 0.1
	_scrivi(e.position + Vector2(0, -34), "INVECCHIA" if verso > 0 else "RINGIOVANISCE", RUGGINE if verso > 0 else FREDDO)
	main.burst(e.position, FREDDO if verso < 0 else Color(0.62, 0.5, 0.36), 14, 45.0, 0.4)
	if verso > 0:
		e.hurt(e.max_hp * parte, Vector2.ZERO, 0.0)
	else:
		e.hp = minf(e.max_hp, e.hp + e.max_hp * parte * 1.2)


## il braccio della spada sparisce dalla figura (che il motore 3D ricrea a ogni cambio)
func _senza_braccio(e: Enemy) -> void:
	var d = sk.dyn.get(e.get_instance_id())
	if d == null or d.has("monco"):
		return
	d["monco"] = true
	var corpo := (d["node"] as Node3D).find_child("Corpo", true, false)
	if corpo == null:
		return
	var spada := corpo.get_node_or_null("Spada") as Node3D
	var lato := 1.0
	if spada != null:
		spada.visible = false
		lato = signf(spada.position.x) if absf(spada.position.x) > 0.02 else 1.0
	for c in corpo.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			var ab: AABB = (c as MeshInstance3D).transform * (c as MeshInstance3D).mesh.get_aabb()
			if ab.get_center().x * lato > 0.12 and (ab.position.x * lato > -0.02 or ab.end.x * lato < 0.02):
				(c as MeshInstance3D).visible = false


func _polvere(e: Enemy) -> void:
	_scrivi(e.position + Vector2(0, -26), "IN POLVERE", RUGGINE)
	main.burst(e.position, Color(0.55, 0.47, 0.36), 30, 55.0, 0.8)
	main.snd("rottura_pietra")
	var b := W3DBuilder.new()
	b.rn.seed = int(e.position.x * 7.0 + e.position.y)
	for i in 9:
		var a := i * 2.4
		var r := 0.32 * sqrt(i / 9.0)
		b.rock(Vector3(cos(a) * r, 0.07, sin(a) * r), Vector3(0.24, 0.12, 0.2), Color(0.5, 0.45, 0.36).darkened(0.05 * (i % 4)), 0.1, 0.3, a)
	for i in 4:
		var a := i * 1.7 + 0.4
		b.box(Transform3D(Basis(Vector3.UP, a), Vector3(cos(a) * 0.22, 0.16, sin(a) * 0.22)), Vector3(0.36, 0.06, 0.07), Color(0.72, 0.68, 0.57), 0.08, 8)
	b.rock(Vector3(0.05, 0.2, 0.02), Vector3(0.2, 0.18, 0.2), Color(0.76, 0.72, 0.62), 0.06, 0.12, 0.3)
	var mi := _mesh(b)
	mi.position = Vector3(e.position.x / 16.0, 0.03, e.position.y / 16.0)
	cumuli.append({"p": e.position, "n": mi, "kind": e.kind})
	_finisce(e)


## per il gioco e' caduto (le missioni lo contano), ma chi se ne va col tempo non lascia istanti
func _finisce(e: Enemy) -> void:
	e.dying = true
	e.xp = 0
	e.trait_ = ""
	main.enemy_died(e)


## a un mucchio di polvere si toglie un anno: lo scheletro torna, senza un braccio
func _rialza(c: Dictionary) -> void:
	cumuli.erase(c)
	c["n"].queue_free()
	var e := _scheletro(c["p"]) if stanza else main.spawn_enemy(str(c["kind"]), c["p"], 1.0, false, Color.WHITE) as Enemy
	for k: Array in [["eta", 3], ["hp0", e.max_hp], ["spd0", e.base_speed], ["dmg0", e.dmg]]:
		e.set_meta(k[0], k[1])
	_eta(e, -1)
	e.hp = e.max_hp


## non e' piu' un nemico: nessuno lo puo' colpire. Uno scheletro torna ragazzino, una bestia un cucciolo da latte
func _bambino(e: Enemy) -> void:
	var ossa: bool = e.kind in ["skeleton", "skel_archer"]
	main.popup(e.position + Vector2(0, -22), "UN RAGAZZINO" if ossa else "APPENA NATO", FREDDO)
	main.burst(e.position, FREDDO, 24, 50.0, 0.6)
	main.snd("time_open")
	var nome := "bambino" if ossa else sk._disegno_name(e, false)
	if nome != "":
		var n3 := sk._make_disegno(nome)
		n3.scale = Vector3.ONE * W3DSkin.DISEGNO_SCALA * (1.0 if ossa else 0.45 * float(e.get_meta("scl0", 1.0)))
		var ap := n3.find_child("Mosse", true, false) as AnimationPlayer
		if ap != null and ap.has_animation("cammina"):
			ap.play("cammina", -1.0, 1.8)
		var o := Node2D.new()
		o.position = e.position
		bimbi.append({"o": o, "n": n3, "t": 0.0})
	_finisce(e)


## scappa lontano da tutti, poi il tempo a cui appartiene se lo riprende
func _bimbi(dt: float) -> void:
	for b in bimbi.duplicate():
		var o: Node2D = b["o"]
		var n3: Node3D = b["n"]
		b["t"] = float(b["t"]) + dt
		var via: Vector2 = (o.position - main.player.position).normalized()
		var prima := o.position
		main.move_body(o, via * 92.0 * dt, 4.0)
		if o.position.distance_to(prima) < 0.3:
			main.move_body(o, via.orthogonal() * 92.0 * dt, 4.0)
		var passo_ := o.position - prima if o.position != prima else via
		if is_instance_valid(n3):
			n3.position = Vector3(o.position.x / 16.0, sk._disegno_y(o.position.x / 16.0, o.position.y / 16.0), o.position.y / 16.0)
			n3.rotation.y = lerp_angle(n3.rotation.y, atan2(-passo_.x, -passo_.y), 0.3)
		if float(b["t"]) > 2.4:
			main.burst(o.position, FREDDO, 18, 30.0, 0.7)
			main.snd("time_suck")
			bimbi.erase(b)
			if is_instance_valid(n3):
				n3.queue_free()
			o.free()


## il soldato ha qualcosa da perdere: ferito, scappa. E chi ha perso il braccio lo si vede
func _soldati(dt: float) -> void:
	for e: Enemy in main.enemies:
		if e == mago or not e.has_meta("eta"):
			continue
		var n := int(e.get_meta("eta"))
		if n == 2 and e.kind in ["skeleton", "skel_archer"]:
			_senza_braccio(e)
		if n == -2 and not _grande(e) and e.hp < e.max_hp * 0.4:
			var via: Vector2 = (e.position - main.player.position).normalized()
			e.stun = 0.1
			main.move_body(e, via * e.base_speed * 1.25 * dt, e.radius)


func _irrompe() -> void:
	squilibrio = 0.0
	irruzioni += 1
	main.say("TROPPI ANNI SMOSSI: IL FUTURO IRROMPE")
	main.shake(8.0)
	main.snd("evento_anomalia")
	for e: Enemy in main.enemies:
		if e == mago or not e.kind in Enemy.MODERN_KINDS or _grande(e) or e.armed or e.position.distance_to(main.player.position) > 260.0:
			continue
		e.arm_modern()
		e.awake = true
		e.set_process(true)
		main.burst(e.position, Color(0.8, 0.4, 1.0), 20, 60.0, 0.5)


# ------------------------------------------------------------------ porta e ponte
func _porta(verso: int) -> void:
	porta += verso
	_rifai_porta()
	var p := Vector2(PORTA.position.x + 0.5, PORTA.position.y + 1.5) * 16.0
	main.burst(p, Color(0.35, 0.24, 0.14) if verso > 0 else FREDDO, 18, 45.0, 0.5)
	main.snd("rottura_legno" if porta >= 2 else ("corda_cigola" if verso > 0 else "porta_chiude"))
	if porta == 1:
		_scrivi(p + Vector2(0, -20), "MARCISCE", RUGGINE)
	elif porta >= 2:
		_scrivi(p + Vector2(0, -20), "CADE A PEZZI", RUGGINE)


func _rifai_porta() -> void:
	for c: Vector2i in _celle(PORTA):
		if porta < 2:
			main.block[c] = true
		else:
			main.block.erase(c)
	var b := W3DBuilder.new()
	b.rn.seed = 5
	var x := PORTA.position.x + 0.5
	var z0 := float(PORTA.position.y)
	var col := Color(0.34, 0.21, 0.12) if porta <= 0 else Color(0.2, 0.17, 0.12)
	if porta < 0:
		col = Color(0.46, 0.29, 0.15)
	if porta < 2:
		for i in 8:
			var h := 2.1
			if porta == 1:
				if i in [2, 5]:
					continue
				h = 1.2 + 0.8 * fposmod(i * 0.37, 1.0)
			b.box(Transform3D(Basis(Vector3.RIGHT, 0.05 * sin(i * 3.0) if porta == 1 else 0.0), Vector3(x, h * 0.5, z0 + 0.19 + i * 0.375)), Vector3(0.24, h, 0.33), col.darkened(0.1 * (i % 3)), 0.08, 8)
		for h2: float in [0.5, 1.6]:
			if porta == 1 and h2 > 1.0:
				continue
			b.box(Transform3D(Basis.IDENTITY, Vector3(x, h2, z0 + 1.5)), Vector3(0.34, 0.16, 2.95), Color(0.16, 0.16, 0.18) if porta <= 0 else Color(0.36, 0.18, 0.09), 0.05, 8)
	else:
		for i in 7:
			var a := i * 1.9
			b.box(Transform3D(Basis(Vector3.UP, a), Vector3(x + 0.6 * sin(a * 2.0), 0.08, z0 + 0.2 + i * 0.42)), Vector3(0.8, 0.07, 0.2), col.darkened(0.08 * (i % 3)), 0.1, 8)
	n_porta.mesh = b.mesh()


func _ponte(verso: int) -> void:
	var intero := ponte == -2
	ponte += verso
	if intero and verso > 0:
		_crolla()
	_rifai_ponte()
	var p := Vector2(PONTE.get_center()) * 16.0 + Vector2(0, 8)
	main.burst(p, Color(0.4, 0.38, 0.36) if verso > 0 else FREDDO, 24, 60.0, 0.5)
	main.snd("rottura_pietra" if verso > 0 else "urto_pietra")
	if ponte == -2:
		main.popup(p + Vector2(0, -20), "IL PONTE COM'ERA", FREDDO)


## chi ci sta sopra va giu'
func _crolla() -> void:
	main.shake(6.0)
	var zona := Rect2(Vector2(PONTE.position) * 16.0, Vector2(PONTE.size) * 16.0)
	for e in main.enemies.duplicate():
		if e != mago and zona.has_point(e.position):
			main.popup(e.position, "PRECIPITA", RUGGINE)
			main.burst(e.position, Color(0.1, 0.1, 0.12), 20, 30.0, 0.8)
			main.enemies.erase(e)
			e.queue_free()
	var pl: Player = main.player
	if zona.has_point(pl.position):
		var ovest := pl.position.x < zona.get_center().x
		pl.position = Vector2(zona.position.x - 10.0 if ovest else zona.end.x + 10.0, pl.position.y)
		pl.hurt(pl.max_hp * 0.3, Vector2.LEFT if ovest else Vector2.RIGHT)


func _rifai_ponte() -> void:
	for c: Vector2i in _celle(PONTE):
		if ponte == -2:
			main.block.erase(c)
		else:
			main.block[c] = true
	var b := W3DBuilder.new()
	b.rn.seed = 9
	var pietra := Color(0.4, 0.39, 0.37) if ponte == -2 else Color(0.31, 0.31, 0.29)
	var lunghi: float = [0.9, 1.55, 2.0][-ponte]      # quanto sporge ciascuna meta'
	for lato in 2:
		var x := 0.25
		while x < lunghi:
			for r in 6:
				var gx: float = PONTE.position.x + x if lato == 0 else PONTE.end.x - x
				if ponte > -2 and x > lunghi - 0.6 and (r * 7 + int(x * 4.0) + lato) % 3 == 0:
					continue
				b.box(Transform3D(Basis.IDENTITY, Vector3(gx, 0.12, PONTE.position.y + 0.25 + r * 0.5)), Vector3(0.48, 0.22, 0.48), pietra.darkened(0.08 * ((r + int(x * 2.0)) % 3)), 0.08, 8)
			for zz: float in [-0.08, 3.08]:
				var gx2: float = PONTE.position.x + x if lato == 0 else PONTE.end.x - x
				b.box(Transform3D(Basis.IDENTITY, Vector3(gx2, 0.34, PONTE.position.y + zz)), Vector3(0.5, 0.5, 0.2), pietra.darkened(0.2), 0.08, 8)
			x += 0.5
	n_ponte.mesh = b.mesh()


func _disegna_baratro() -> W3DBuilder:
	var b := W3DBuilder.new()
	b.rn.seed = 3
	var r := BARATRO
	var x0 := float(r.position.x)
	var x1 := float(r.end.x)
	var z0 := float(r.position.y)
	var orlo := Color(0.13, 0.12, 0.115)
	for c: Vector2i in _celle(BARATRO):      # il vuoto, a quadretti: il mondo curva, un piano unico sparirebbe sotto il pavimento
		for q in 4:
			var a := Vector3(c.x + 0.5 * (q % 2), 0.16, c.y + 0.5 * (q / 2))
			b.quad(a, a + Vector3(0.5, 0, 0), a + Vector3(0.5, 0, 0.5), a + Vector3(0, 0, 0.5), Color(0.004, 0.004, 0.007))
	for lato in 2:      # la parete che scende nel buio
		var xa := x0 if lato == 0 else x1
		var s := 1.0 if lato == 0 else -1.0
		for i in 26:
			var za := z0 + i * 0.5
			var larga := 0.35 + 0.3 * fposmod(i * 0.618, 1.0)
			b.quad(Vector3(xa, 0.17, za), Vector3(xa + s * larga, 0.17, za), Vector3(xa + s * larga, 0.17, za + 0.5), Vector3(xa, 0.17, za + 0.5), orlo.darkened(0.25 + 0.4 * fposmod(i * 0.37, 1.0)))
			b.quad(Vector3(xa + s * larga, 0.165, za), Vector3(xa + s * (larga + 0.35), 0.165, za), Vector3(xa + s * (larga + 0.35), 0.165, za + 0.5), Vector3(xa + s * larga, 0.165, za + 0.5), orlo.darkened(0.75))
			b.rock(Vector3(xa - s * 0.05, 0.18, za + 0.25), Vector3(0.42, 0.24, 0.5), Color(0.27, 0.26, 0.25).darkened(0.12 * (i % 3)), 0.12, 0.35, i * 1.3)
	return b


# ------------------------------------------------------------------ lo stregone: gli stessi due poteri, contro
func _eta_mago(verso: int) -> void:
	var n := int(mago.get_meta("eta")) + verso
	mago.set_meta("eta", n)
	mago.base_speed = float(mago.get_meta("spd0")) * pow(0.86, n)
	mago.awake = true
	mago.set_process(true)
	if verso > 0:
		_scrivi(mago.position + Vector2(0, -30), "INVECCHIA", RUGGINE)
		mago.hurt(mago.max_hp * 0.14, Vector2.ZERO, 0.0)
	else:      # togliergli anni lo rende giovane: piu' svelto e piu' sano
		main.popup(mago.position + Vector2(0, -30), "RINGIOVANISCE", FREDDO)
		mago.hp = minf(mago.max_hp, mago.hp + mago.max_hp * 0.12)
	mago_stato = ""
	mago_cd = maxf(mago_cd, 1.2)


func _mago(dt: float) -> void:
	if mago == null or not is_instance_valid(mago) or mago.dying or not main.enemies.has(mago):
		mago_stato = ""
		return
	if not mago.awake:
		return
	var pl: Player = main.player
	var d := mago.position.distance_to(pl.position)
	if mago_stato == "":
		mago_cd -= dt
		if mago_cd > 0.0 or mago.tel > 0.0 or mago.lunge > 0.0:
			return
		mago_hp = mago.hp
		mago_t = 0.0
		mago_cumulo = null
		if mago_anni > 0 and d < 200.0:
			mago_stato = "lancia"
			main.snd("laser_charge")
			return
		for c in cumuli:
			if (c["p"] as Vector2).distance_to(mago.position) < 170.0:
				mago_cumulo = c
				break
		if mago_cumulo != null:
			mago_stato = "cumulo"
		elif mano > 0 and d < 135.0:
			mago_stato = "ruba"
		else:      # niente da rubare: prende un anno dalle pietre intorno
			mago_stato = "pietre"
		main.snd("time_suck")
		return
	# mentre lo fa sta fermo, e un colpo lo interrompe: vale per lui come per Kilgore
	mago.stun = 0.08
	mago_t += dt
	if mago.hp < mago_hp - 0.5:
		main.popup(mago.position + Vector2(0, -30), "SPEZZATO", RUGGINE)
		mago_stato = ""
		mago_cd = 2.6
		return
	match mago_stato:
		"cumulo":
			if not cumuli.has(mago_cumulo):
				mago_stato = ""
				mago_cd = 1.5
			elif mago_t > 1.3:
				_zona(mago_cumulo["p"], -1, mago)
				mago_anni += 1
				mago_stato = ""
				mago_cd = 1.8
		"ruba":
			if d > 150.0 or mano <= 0:
				mago_stato = ""
				mago_cd = 1.8
			elif mago_t > 0.8:
				mano -= 1
				mago_anni += 1
				mago_t = 0.2
				main.snd("soul")
				if mago_anni >= 3:
					mago_stato = ""
					mago_cd = 1.0
		"pietre":
			if mago_t > 1.2:
				_zona(mago.position, -1, mago)      # cio' che gli sta attorno ringiovanisce: assi, alberi, scheletri col braccio
				mago_anni += 1
				mago_stato = ""
				mago_cd = 0.8
		"lancia":
			if mago_t < 0.6:
				mago_mira = pl.position
			elif mago_t > 0.95:
				_colpo_mago(pl)


func _colpo_mago(pl: Player) -> void:
	var n := mago_anni
	mago_anni = 0
	mago_stato = ""
	mago_cd = 3.0
	main.snd("zap")
	main.shake(2.0)
	_soffio(mago.position, mago_mira, 40, TERRA)
	_onda("mago")
	var dentro: bool = pl.position.distance_to(mago_mira) < ZONA * 0.8
	if dentro and pl.inv <= 0.0 and pl.parry_t > 0.0:      # parati: gli tornano addosso
		pl.try_parry(mago)
		_soffio(pl.position, mago.position, 40, TERRA)
		for i in n:
			if is_instance_valid(mago) and not mago.dying:
				_zona(mago.position, 1)
		return
	for i in n:      # la zona invecchia tutta: anche i suoi scheletri, se ce li hai portati dentro
		_zona(mago_mira, 1, mago)
	if not dentro or pl.inv > 0.0:
		return
	# gli anni entrano in Kilgore: lo rallentano, ma adesso sono suoi da usare
	var posto := mini(n, MAX_MANO - mano)
	mano += posto
	pl.hurt(mago.dmg * 0.45 + 14.0 * (n - posto), (pl.position - mago.position).normalized())
	main.popup(pl.position + Vector2(0, -24), "INVECCHI", RUGGINE)


# ------------------------------------------------------------------ cio' che si vede
## Kilgore porta gli anni addosso: ingrigisce
func _vecchiaia() -> void:
	var d = sk.dyn.get(main.player.get_instance_id())
	if d == null or not is_instance_valid(d["node"]):
		return
	var n3: Node3D = d["node"]
	n3.rotation.x = -0.05 * mano      # si piega in avanti
	if velato == n3 and velo_n == mano:
		return
	velato = n3
	velo_n = mano
	var velo: StandardMaterial3D = null
	if mano > 0:
		velo = StandardMaterial3D.new()
		velo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		velo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		velo.albedo_color = Color(0.34, 0.32, 0.29, 0.09 * mano)
	for mi: MeshInstance3D in n3.find_children("*", "MeshInstance3D", true, false):
		mi.material_overlay = velo


func _via_velo() -> void:
	if velato != null and is_instance_valid(velato):
		(velato as Node3D).rotation.x = 0.0
		for mi: MeshInstance3D in (velato as Node3D).find_children("*", "MeshInstance3D", true, false):
			mi.material_overlay = null


func _v(p: Vector2, h := 0.9) -> Vector3:
	return Vector3(p.x / 16.0, h + (sk.elev_at(p.x / 16.0, p.y / 16.0) if sk.world_on else 0.0), p.y / 16.0)


# ---- la zona: l'immagine che si altera
func _mostra(id: String, p: Vector2, verso: float, quanto := 1.0) -> void:
	if not zone.has(id):
		var mi := MeshInstance3D.new()
		var piano := PlaneMesh.new()
		piano.size = Vector2.ONE * (ZONA / 16.0) * 2.5
		mi.mesh = piano
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/tempo_zona.gdshader")
		m.render_priority = 100
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 60.0
		vista.add_child(mi)
		zone[id] = {"n": mi, "m": m, "forza": 0.0, "vuole": 0.0, "onda": 1.0, "p": p, "verso": verso}
	var z: Dictionary = zone[id]
	if float(z["verso"]) != verso:
		z["forza"] = 0.0
	z["p"] = p
	z["verso"] = verso
	z["vuole"] = quanto
	z["resta"] = 0.35


func _onda(id: String) -> void:
	if zone.has(id):
		zone[id]["onda"] = 0.0
		zone[id]["resta"] = 0.45


func _zone(dt: float) -> void:
	for id: String in zone:
		var z: Dictionary = zone[id]
		z["resta"] = float(z.get("resta", 0.0)) - dt
		if float(z["resta"]) <= 0.0:
			z["vuole"] = 0.0
		z["forza"] = move_toward(float(z["forza"]), float(z["vuole"]), dt * (5.0 if float(z["vuole"]) > float(z["forza"]) else 2.2))
		z["onda"] = minf(1.0, float(z["onda"]) + dt * 2.6)
		var mi: MeshInstance3D = z["n"]
		mi.visible = float(z["forza"]) > 0.01
		mi.position = _v(z["p"], 0.3)
		var m: ShaderMaterial = z["m"]
		m.set_shader_parameter("forza", z["forza"])
		m.set_shader_parameter("verso", z["verso"])
		m.set_shader_parameter("onda", z["onda"])
		m.set_shader_parameter("ora", t)


# ---- la sabbia: gli anni sono granelli che si staccano dalle cose
func _grano(da: Vector3, meta: Variant, dur: float, c: Color) -> void:
	if grani.size() > 320:
		return
	var curva := Vector3(randf_range(-1, 1), randf_range(0.2, 0.9), randf_range(-1, 1)) * da.distance_to(_fine_grano(meta)) * 0.28
	grani.append([da, meta, 0.0, dur * randf_range(0.8, 1.25), curva, c.darkened(randf() * 0.45), randf_range(0.035, 0.075)])


func _fine_grano(meta: Variant) -> Vector3:
	if meta is Vector3:
		return meta
	return _v(meta.position, 1.05) if is_instance_valid(meta) else Vector3.ZERO


## dalle cose nella zona verso chi se li prende: si alza prima, poi corre
func _aspira(p: Vector2, chi: Node2D, quanti: int) -> void:
	for i in quanti:
		var a := randf() * TAU
		_grano(_v(p + Vector2(cos(a), sin(a)) * ZONA * 0.85 * sqrt(randf()), randf_range(0.05, 0.9)), chi, 0.55, OSSO)


func _soffio(da: Vector2, a: Vector2, quanti: int, c: Color) -> void:
	for i in quanti:
		var g := randf() * TAU
		_grano(_v(da, 1.0), _v(a + Vector2(cos(g), sin(g)) * ZONA * 0.8 * sqrt(randf()), 0.1), 0.3, c)


## una scaglia allungata nel verso in cui va
func _scaglia(p: Vector3, dir: Vector3, r: float, c: Color) -> void:
	var d := Vector3(dir.x, 0, dir.z)
	d = d.normalized() if d.length() > 0.001 else Vector3.RIGHT
	var l := Vector3(-d.z, 0, d.x) * r * 0.55
	d *= r * 1.7
	for v: Vector3 in [-d, l, d, -d, d, -l]:
		nastri.surface_set_color(c)
		nastri.surface_add_vertex(p + v)


func _nastri() -> void:
	var dt := get_process_delta_time()
	var pl: Player = main.player
	semina += minf(dt, 0.1) * 60.0
	var nuovi := int(semina)      # quante semine da un sessantesimo: la sabbia non dipende dai fotogrammi
	semina -= nuovi
	var ora_semina := nuovi > 0
	if togli_t >= 0.0 and preso != null:
		_mostra("mia", _dove(preso), -1.0)
		if ora_semina:
			_aspira(_dove(preso), pl, (3 + tolti) * nuovi)
	elif metti_t >= 0.0 and _vale(preso, 1):
		_mostra("mia", _dove(preso), 1.0, 0.7 + 0.1 * scatto)
	if is_instance_valid(mago) and main.enemies.has(mago):
		match mago_stato:
			"cumulo":
				if cumuli.has(mago_cumulo):
					_mostra("mago", mago_cumulo["p"], -1.0)
					if ora_semina:
						_aspira(mago_cumulo["p"], mago, 3 * nuovi)
			"ruba":
				if ora_semina:
					for i in 3:
						_grano(_v(pl.position, randf_range(0.4, 1.3)), mago, 0.5, OSSO)
			"pietre":
				_mostra("mago", mago.position, -1.0)
				if ora_semina:
					_aspira(mago.position, mago, 2 * nuovi)
			"lancia":      # la macchia dice dove cadra': prima segue, poi si ferma e si fa scura, ed e' il momento di spostarsi o parare
				_mostra("mago", mago_mira, 1.0, 1.0 if mago_t >= 0.6 else 0.7)
	_zone(dt)
	nastri.clear_surfaces()
	var con_mago: bool = mago_anni > 0 and is_instance_valid(mago) and main.enemies.has(mago)
	grani = grani.filter(func(g: Array) -> bool:
		g[2] = float(g[2]) + dt / float(g[3])
		return float(g[2]) < 1.0 and (g[1] is Vector3 or is_instance_valid(g[1])))
	if grani.is_empty() and mano <= 0 and not con_mago:
		return
	nastri.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for g: Array in grani:
		var k := pow(float(g[2]), 1.8)
		var k2 := minf(1.0, k + 0.03)
		var b := _fine_grano(g[1])
		var q: Vector3 = (g[0] as Vector3).lerp(b, k) + (g[4] as Vector3) * sin(k * PI)
		var q2: Vector3 = (g[0] as Vector3).lerp(b, k2) + (g[4] as Vector3) * sin(k2 * PI)
		var vis := minf(1.0, float(g[2]) * 6.0) * minf(1.0, (1.0 - float(g[2])) * 5.0)
		_scaglia(q, q2 - q, float(g[6]), Color(g[5], vis))
		_scaglia(q - (q2 - q) * 0.8, q2 - q, float(g[6]) * 0.6, Color(g[5], vis * 0.45))
	_sabbia(pl.position, mano, metti_t >= 0.0)
	if con_mago:
		_sabbia(mago.position, mago_anni, mago_stato == "lancia")
	nastri.surface_end()


## gli anni addosso: ognuno e' un filo di sabbia che gira attorno a chi li porta; carichi, si stringono
func _sabbia(p: Vector2, quanti: int, stretta: bool) -> void:
	var c := _v(p, 0.75)
	for i in quanti:
		var alt := 0.18 * (i % 3)
		for j in 9:
			var a := t * (6.0 if stretta else 1.9) * (1.0 if i % 2 == 0 else -1.0) + TAU * i / quanti - j * 0.13 * (1.0 if i % 2 == 0 else -1.0)
			var r := (0.42 if stretta else 0.66) + 0.05 * sin(a * 3.0 + i)
			var o := Vector3(cos(a), 0, sin(a))
			_scaglia(c + o * r + Vector3(0, alt + 0.05 * sin(a * 2.0 + i), 0), Vector3(-o.z, 0, o.x), 0.05 - 0.004 * j, Color(OSSO.lerp(TERRA, 0.12 * (j % 4)), 0.95 - 0.09 * j))
