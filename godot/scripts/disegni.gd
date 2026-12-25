class_name Disegni
## I personaggi "disegnati male" (scenes/personaggi/<scena>.tscn): quale scena usa ogni tipo del gioco, e il suo
## ritratto (assets/ritratti/<scena>.png, fatto da scripts/ritratti_costruisci.gd) per bestiario, inventario e classi.

## le cutscene prendono le figure come le vede il giocatore: quelle inquietanti, se l'impostazione e' accesa (la tiene W3DSkin)
static var inquieto := true


static func file(nome: String) -> String:
	var inq := "res://scenes/personaggi/inquieti/%s.tscn" % nome
	return inq if inquieto and ResourceLoader.exists(inq) else "res://scenes/personaggi/%s.tscn" % nome


## altezza dei personaggi disegnati rispetto alle scene (6 dic: piu' compatti e buffi, -25%; 7 dic riportata a -15%; solo l'altezza, le altre proporzioni restano)
const ALTEZZA := 0.85
## scene che NON si abbassano: canidi (bestia = lupo, volpe), volatili (uccello, corvo, pipistrello, arpia), i colossi dei boss,
## il libro, la sagoma del sogno e il fuoco fatuo
const SENZA_ALTEZZA := ["bestia", "volpe", "uccello", "corvo", "pipistrello", "arpia", "gargoyle_colosso", "gigante_ghiaccio", "colosso_brace",
		"madre_melme", "libro_rituale", "sagoma_sogno", "fuoco_fatuo"]

## nemici, campioni e custodi (Enemy.kind)
const NEMICI := {
	"rat": "ratto", "kobold": "coboldo", "goblin": "goblin", "goblin_archer": "goblin_arciere", "goblin_shaman": "goblin_sciamano",
	"skeleton": "scheletro", "skel_archer": "scheletro_arciere", "zombie": "zombi", "ghoul": "ghoul", "wraith": "spettro",
	"bat": "pipistrello", "crow": "corvo", "wolf": "bestia", "spider": "ragno", "cultist": "adepto", "toad": "rospo",
	"ooze": "melma", "ooze_small": "melma", "lizardman": "lucertoloide", "harpy": "arpia", "orc": "orco", "troll": "troll",
	"ogre": "ogre", "gargoyle": "gargoyle", "imp": "diavoletto", "wisp": "fuoco_fatuo",
	"occhio": "occhio_alato", "occhio_grosso": "occhio_grosso", "teschio": "teschio_alato",
	"knight_fallen": "cavaliere_caduto", "reaper": "mietitore", "summoner": "evocatore", "abomination": "abominio",
	"frost_mage": "mago_gelo", "berserker": "berserker", "plague_doc": "medico_peste",
	"boss_jailer": "carceriere", "boss_wraith": "falciatore", "boss_gargoyle": "gargoyle_colosso", "boss_hanged": "impiccato",
	"boss_ooze": "madre_melme", "boss_yeti": "gigante_ghiaccio", "boss_forge": "colosso_brace", "vampire": "vampiro",
	"maggiordomo": "maggiordomo", "boss_malora": "maggiordomo",
}
## paesani (Villager.role)
const PAESANI := {
	"contadino": "contadino", "contadina": "contadina", "anziano": "anziano", "fabbro": "fabbro", "guardia": "guardia",
	"monaco": "monaco", "bambino": "bambino", "cacciatore": "cacciatore",
	# echi del Cronotone (echoes.gd)
	"eco_tron": "eco_tron", "eco_tron_r": "eco_tron_r", "eco_tron_g": "eco_tron_g", "eco_marvin": "eco_marvin", "eco_vogon": "eco_vogon",
}
## animali (Critter.kind)
const ANIMALI := {"deer": "cervo", "rabbit": "coniglio", "bird": "uccello", "frog": "rana", "fox": "volpe", "rat": "ratto"}
## personaggi fissi (Prop npc_id; "elder" e' l'anziano del villaggio)
const FISSI := {
	"becchino": "becchino", "eremita": "eremita", "strega": "strega", "sacerdote": "sacerdote", "eremita_ghiaccio": "anacoreta",
	"fabbro": "fabbro", "messaggero": "messaggero", "fuggiasco": "fuggiasco", "contadino_assalto": "contadino_torcia", "elder": "anziano", "kurt": "speziale",
}
## classi del giocatore (Rpg.CLASSES)
const CLASSI := {"negromante": "eroe", "cavaliere": "cavaliere", "cacciatore": "cl_cacciatore", "chierico": "chierico"}
## l'arma in mano al giocatore: famiglia (Rpg.FAM) -> nodo "Arma_<...>" della sua scena
const ARMI := {"sword": "spada", "greatsword": "spadone", "dagger": "pugnale", "staff": "bastone", "bow": "arco", "hammer": "martello",
	"spear": "lancia", "pistol": "pistola", "laserpistol": "pistola", "smg": "pistola", "shotgun": "fucile", "rocket": "fucile",
	"plasma": "fucile", "chainsaw": "motosega", "lightsaber": "laser"}
## le armi che hanno le scene del giocatore (nodi Arma_<nome> nel braccio destro)
const ARMI_GIOCATORE := ["spada", "spadone", "pugnale", "bastone", "arco", "martello", "lancia", "pistola", "fucile", "motosega", "laser"]


static func arma_di(fam: String) -> String:
	return str(ARMI.get(fam, "spada"))


## la scena e il ritratto del giocatore della classe, con l'arma della famiglia data
static func ritratto_giocatore(cls: String, fam: String, px := 0) -> Texture2D:
	var sc := str(CLASSI.get(cls, "eroe"))
	var t := ritratto("%s__%s" % [sc, arma_di(fam)], px)
	return t if t != null else ritratto(sc, px)

static var _ritratti := {}


static func scena_nemico(kind: String) -> String:
	return str(NEMICI.get(kind, ""))


## il ritratto disegnato di una scena (null se non c'e'); px > 0: gia' rimpicciolito bene a quella misura
## (il gioco disegna a bassa risoluzione senza filtri: ridotto al volo sarebbe pieno di buchi)
static func ritratto(scena: String, px := 0) -> Texture2D:
	if scena == "":
		return null
	var key := "%s@%d" % [scena, px]
	if _ritratti.has(key):
		return _ritratti[key]
	var p := "res://assets/ritratti/%s.png" % scena
	var im: Image = null
	if ResourceLoader.exists(p):
		var t := load(p) as Texture2D
		if px <= 0:
			_ritratti[key] = t
			return t
		im = t.get_image()
	elif FileAccess.file_exists(p):        # appena fatto dal laboratorio, non ancora importato
		im = Image.load_from_file(ProjectSettings.globalize_path(p))
	if im == null:
		_ritratti[key] = null
		return null
	if im.is_compressed():
		im.decompress()
	if px > 0:
		im.resize(px, px, Image.INTERPOLATE_LANCZOS)
	_ritratti[key] = ImageTexture.create_from_image(im)
	return _ritratti[key]
