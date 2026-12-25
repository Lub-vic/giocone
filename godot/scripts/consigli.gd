class_name Consigli
extends RefCounted
## Consigli: brevi promemoria che compaiono solo quando servono, cioe' quando il giocatore ha sotto mano la mossa giusta e
## non la fa (Cronotone carico e nessuna evocazione, bolla aperta e nessun lancio, materiali per una corazza e nessuna
## forgia...). Li mostra tutorial.gd, uno alla volta e dopo i comandi di base. Ognuno smette per sempre appena la mossa e'
## stata fatta qualche volta, o dopo MAX apparizioni: chi ha capito non li vede piu'.

const CHIAVE := "consigli"      # persist: {"n": {mossa: quante volte}, "v": {consiglio: quante volte visto}}

# id: [mossa che lo spegne, quante volte, apparizioni massime, secondi prima di ripeterlo]
const TUTTI := {
	"lancia": ["lancia", 3, 8, 0.0],
	"cura": ["cura", 6, 5, 40.0],
	"schiva": ["schiva", 40, 4, 60.0],
	"evoca": ["evoca", 1, 4, 30.0],
	"branco": ["evoca", 6, 4, 90.0],
	"usa": ["usa", 2, 3, 90.0],
	"magia": ["magia", 12, 3, 90.0],
	"indossa": ["indossa", 3, 4, 120.0],
	"livello": ["livello", 2, 3, 150.0],
	"crono": ["forgia_crono", 1, 3, 180.0],
	"armatura": ["forgia_armatura", 2, 3, 180.0],
	"arma": ["forgia_arma", 1, 3, 180.0],
}
const LOTTA := ["lancia", "cura", "schiva", "evoca", "branco", "usa", "magia"]
const CALMA := ["indossa", "livello", "crono", "armatura", "arma"]
const CALMO_DA := 5.0           # secondi senza nemici prima di parlare di forgia e borsa

static var _attesa := {}        # consiglio -> secondi che mancano
static var _calmo := 0.0
static var _persa := 0.0        # quota di vita persa di recente (cala da se')
static var _hp := -1.0
static var _pieno := 0.0        # da quanto il mana e' pieno in mezzo ai nemici
static var _conto := 0.0
static var _pronte := {}        # tipo di forgia ("arma", "armatura", "crono") -> [scheda, scelte]


static func _dati(m) -> Dictionary:
	if not m.persist.has(CHIAVE):
		m.persist[CHIAVE] = {"n": {}, "v": {}}
	return m.persist[CHIAVE]


## il giocatore ha fatto la mossa
static func fatto(m, mossa: String) -> void:
	if m == null or not m.persist is Dictionary:
		return
	var n: Dictionary = _dati(m)["n"]
	n[mossa] = int(n.get(mossa, 0)) + 1


static func volte(m, mossa: String) -> int:
	return int((_dati(m)["n"] as Dictionary).get(mossa, 0))


static func _spento(m, id: String) -> bool:
	var c: Array = TUTTI[id]
	return volte(m, c[0]) >= int(c[1]) or int((_dati(m)["v"] as Dictionary).get(id, 0)) >= int(c[2])


static func azzera() -> void:
	_attesa.clear()
	_pronte.clear()
	_calmo = 0.0
	_persa = 0.0
	_hp = -1.0


## si parla al giocatore solo quando comanda lui l'eroe
static func _si_puo(m) -> bool:
	if m.state != "play" or m.inv_open or m.side_scroll_active or m.ufo != null or m.side_road != null or m.run_mode:
		return false
	if m.msg_t > 0.0 and m.boss != null:
		return false
	var sk = m.skin
	return not (sk is W3DSkin and (sk.ufo_show_active() or (sk.cine != null and sk.cine.active)))


## tiene il conto di cio' che succede; va chiamata a ogni fotogramma di gioco
static func segui(m, dt: float, vicini: int) -> void:
	var p = m.player
	for k in _attesa:
		_attesa[k] = float(_attesa[k]) - dt
	_calmo = _calmo + dt if vicini == 0 else 0.0
	if _hp >= 0.0 and p.hp < _hp:
		_persa += (_hp - p.hp) / maxf(p.max_hp, 1.0)
	_hp = p.hp
	_persa = maxf(0.0, _persa - dt * 0.06)
	if Input.is_action_just_pressed("dash"):
		_persa = 0.0
		fatto(m, "schiva")
	if Input.is_action_just_pressed("flask"):
		fatto(m, "cura")
	if Input.is_action_just_pressed("spell1") or Input.is_action_just_pressed("spell2"):
		_pieno = 0.0
		fatto(m, "magia")
	_pieno = _pieno + dt if vicini >= 2 and p.mana >= p.max_mana * 0.95 else 0.0
	_conto -= dt
	if _conto <= 0.0:
		_conto = 2.0
		_pronte = ricette(m) if vicini == 0 else _pronte


## che cosa si potrebbe forgiare adesso coi materiali che si hanno: tipo -> [scheda, scelte, nome]
static func ricette(m) -> Dictionary:
	var out := {}
	var p = m.player
	if p == null or m.run_mode:
		return out
	for id in Chrono.JUNK:
		if int(Chrono.owned.get(id, 0)) > 0 and not out.has("crono"):
			_prova(m, out, "crono", 4, [id])
	for pezzo in ["torso", "testa", "gambe"]:
		if p.armor.has(pezzo) or out.has("armatura"):
			continue
		for mat in ["minerale", "osso", "pelle", "legna"]:
			_prova(m, out, "armatura", 2, [pezzo, mat, "", 1])
	if p.wslots[1] == null and not p.bag.any(func(b): return str(b["k"]) == "w"):
		for fam in _famiglie(p):
			for testa in ["minerale", "osso", "legna"]:
				for presa in ["pelle", "legna", "osso", "minerale"]:
					_prova(m, out, "arma", 0, [fam, testa, presa, "", 1])
	return out


static func _prova(m, out: Dictionary, tipo: String, scheda: int, scelte: Array) -> void:
	if out.has(tipo):
		return
	var r: Dictionary = Forge.make(scheda, scelte, m.player)
	if str(r.get("err", "")) == "" and m.craft_afford(r["cost"]):
		out[tipo] = [scheda, scelte, str((r["lines"] as Array)[0])]


## le famiglie di armi adatte agli attributi del personaggio, dalla piu' adatta; quella gia' in mano va in fondo
static func _famiglie(p) -> Array:
	var att := [p.a("for"), p.a("des"), p.a("int"), p.a("fed")]
	var voti := {}
	for f: String in Forge.FAMS:
		var v := 0.0
		for i in 4:
			v += float(Stats.SCALE[f][i]) * float(att[i])
		voti[f] = v - (100.0 if str(p.weapon()["f"]) == f else 0.0)
	var l: Array = Forge.FAMS.duplicate()
	l.sort_custom(func(a, b): return float(voti[a]) > float(voti[b]) if float(voti[a]) != float(voti[b]) else Forge.FAMS.find(a) < Forge.FAMS.find(b))
	return l


## la situazione in cui il consiglio serve davvero
static func serve(m, id: String, vicini: int) -> bool:
	var p = m.player
	match id:
		"lancia":
			return m.can_throw_chrono_bubble() and vicini >= 1
		"cura":
			return p.flasks > 0 and p.hp < p.max_hp * 0.35 and vicini > 0
		"schiva":
			return _persa > 0.4 and vicini > 0
		"evoca", "branco":
			return Story.has_chrono(m) and not Story.sing_wait(m) and p.chrono >= Chrono.COST and not is_instance_valid(m.active_chrono_bubble) \
					and vicini >= (4 if id == "branco" else 1)
		"usa":
			return vicini >= 2 and str(m.item_current()).begins_with("b:chrono:")
		"magia":
			return _pieno > 8.0
		"indossa":
			return _calmo > CALMO_DA and _meglio_in_borsa(m)
		"livello":
			return _calmo > CALMO_DA and m.area == "world" and p.souls >= Upgrades.cost(p.lv) and _falo_acceso(m)
		"crono", "armatura", "arma":
			return _calmo > CALMO_DA and m.area == "world" and _pronte.has(id) and _falo_acceso(m)
	return false


## in borsa c'e' un'armatura per uno spazio vuoto, o una seconda arma con la mano libera
static func _meglio_in_borsa(m) -> bool:
	var p = m.player
	for b: Dictionary in p.bag:
		if str(b["k"]) == "a" and not p.armor.has(str(b["a"]["slot"])):
			return true
		if str(b["k"]) == "w" and (p.wslots[1] == null or int(b["w"]["r"]) > int(p.weapon()["r"])):
			return true
	return false


## c'e' un campo dove riposare: prima della liberazione del villaggio il falo' non si usa
static func _falo_acceso(m) -> bool:
	return Story.is_done(m, Story.INV)


## il consiglio da mostrare adesso, o ""
static func scegli(m, vicini: int, solo_urgenti := false) -> String:
	if not _si_puo(m):
		return ""
	for id: String in (["lancia"] if solo_urgenti else LOTTA + CALMA):
		if _spento(m, id) or float(_attesa.get(id, 0.0)) > 0.0 or not serve(m, id, vicini):
			continue
		var v: Dictionary = _dati(m)["v"]
		v[id] = int(v.get(id, 0)) + 1
		_attesa[id] = float(TUTTI[id][3])
		return id
	return ""


static func durata(id: String) -> float:
	return 6.0 if id in LOTTA else 9.0


## [tasti, testo]
static func testo(m, id: String) -> Array:
	var pad: bool = m.use_pad
	var k := func(a: String) -> String: return Keybinds.pad_text(a) if pad else Keybinds.key_text(a)
	match id:
		"lancia":
			return [[k.call("summon")], "PREMI ANCORA: E' UNA BOMBA TEMPORALE"]
		"cura":
			return [[k.call("flask")], "VITA BASSA: BEVI LA FIALA"]
		"schiva":
			return [[k.call("dash")], "TROPPI COLPI: ROTOLA VIA"]
		"evoca":
			return [[k.call("summon")], "CRONOTONE CARICO: EVOCA UN OGGETTO DAL TEMPO"]
		"branco":
			return [[k.call("summon")], "SEI CIRCONDATO: EVOCA E SCAGLIA"]
		"usa":
			return [[k.call("item_use")], "USA L'OGGETTO EVOCATO CHE HAI IN CINTURA"]
		"magia":
			return [[k.call("spell1"), k.call("spell2")], "IL MANA E' PIENO: USA LE MAGIE"]
		"indossa":
			return [["SELECT" if pad else "I"], "HAI QUALCOSA DI MEGLIO IN BORSA: INDOSSALO"]
		"livello":
			return [[], "ISTANTI PRONTI: RIPOSA AL FALO' E SALI DI LIVELLO"]
		"crono":
			return [[], "AL FALO' GLI OGGETTI EVOCATI DIVENTANO ARMI E ARMATURE"]
		"armatura":
			return [[], "HAI I MATERIALI PER UN'ARMATURA: FORGIALA AL FALO'"]
		"arma":
			return [[], "HAI I MATERIALI PER UN'ALTRA ARMA: FORGIALA AL FALO'"]
	return [[], ""]
