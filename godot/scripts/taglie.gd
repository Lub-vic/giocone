class_name Taglie
extends RefCounted
## TAGLIE (fuori dalla strada principale): un nemico con nome per ogni regione del mondo aperto, piu' forte del solito, che
## custodisce un premio che non si trova altrove (una reliquia, un'arma e molte anime). Stanno dove la zona e' dura: il livello
## consigliato e' scritto nel diario (J) con la direzione, e la taglia si riscuote una volta sola.

const CHIAVE := "taglie"

## regione (indice di Game.BIO / SEEDS), id, nome, cosa e' successo, tipo di campione
const LISTA := [
	{"bi": 1, "id": "t_cimitero", "nome": "LA VEDOVA DI PIETRA", "chi": "reaper", "testo": "UNA MIETITRICE CHE PIANGE SULLE TOMBE SENZA NOME: CHI SI AVVICINA NON TORNA."},
	{"bi": 2, "id": "t_bosco", "nome": "IL CACCIATORE IMPICCATO", "chi": "knight_fallen", "testo": "UN CAVALIERE APPESO DA SECOLI SCENDE DALL'ALBERO QUANDO SENTE PASSI."},
	{"bi": 3, "id": "t_palude", "nome": "LA MADRE DEL FANGO", "chi": "abomination", "testo": "NELLA PALUDE C'E' UNA COSA CHE INGHIOTTE I BARCAIOLI. DICONO CHE ABBIA UN NOME."},
	{"bi": 4, "id": "t_cattedrale", "nome": "L'ULTIMO CHIERICO", "chi": "summoner", "testo": "NELLE ROVINE DELLA CATTEDRALE UN VECCHIO EVOCA ANCORA I SUOI FEDELI MORTI."},
	{"bi": 5, "id": "t_gelo", "nome": "LA REGINA DEL GELO", "chi": "frost_mage", "testo": "NEL GELO UNA STREGONE NON HA MAI SMESSO DI NEVICARE. NESSUNO L'HA VISTA IN FACCIA."},
	{"bi": 6, "id": "t_forge", "nome": "IL FABBRO DI BRACE", "chi": "berserker", "testo": "NELLE FONDERIE UN GIGANTE BATTE ANCORA IL FERRO SU UN'INCUDINE ROVENTE."},
]


static var posizioni := {}      # id -> posizione (px), messa alla costruzione del mondo


static func fatte(m) -> Dictionary:
	if not m.persist.has(CHIAVE):
		m.persist[CHIAVE] = {}
	return m.persist[CHIAVE]


## livello consigliato di una regione (stessa formula di Enemy.nivel): zona iniziale ~2, +3.4 a ogni gradino di pericolo
static func liv_zona(m, bi: int) -> int:
	var mult: float = 1.0 + int(Game.BIO[bi]["tier"]) * 0.28 + 0.08
	return clampi(roundi(1.0 + (mult - 1.0) * 12.0), 1, 60)


static func liv_taglia(t: Dictionary) -> int:
	var mult := _mult(t)
	return clampi(roundi(1.0 + (mult - 1.0) * 12.0) + 3, 1, 60)      # i campioni valgono +3


static func _mult(t: Dictionary) -> float:
	return 1.0 + int(Game.BIO[int(t["bi"])]["tier"]) * 0.28 + 0.08 + 0.25


## da chiamare alla costruzione del mondo aperto: mette in `spawns` i nemici con taglia non ancora riscossa
static func world_setup(m) -> void:
	var fat := fatte(m)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(m.world_seed) * 4217 + 91
	for t: Dictionary in LISTA:
		posizioni[str(t["id"])] = Vector2.ZERO
		var bi: int = int(t["bi"])
		var centro: Vector2i = m.SEEDS[bi]
		var trovato := false
		for att in 400:
			var c: Vector2i = centro + Vector2i(Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(10.0, 34.0))
			if not m.inb(c) or not m.is_floor(c) or m.block.has(c) or m.outside[m.idx(c)] == 1 or m.water[m.idx(c)] == 1:
				continue
			if m.biome_at(c.x, c.y) != bi:
				continue
			if PaesePalude.al_sicuro(Vector2(c)):
				continue
			posizioni[str(t["id"])] = m.cell_pos(c)
			trovato = true
			break
		if not trovato or fat.has(str(t["id"])):
			continue
		m.spawns.append({"k": str(t["chi"]), "pos": posizioni[str(t["id"])], "mult": _mult(t), "elite": true, "tint": Color(1.0, 0.86, 0.6),
			"force": true, "taglia": str(t["id"]), "nome": str(t["nome"])})


static func da_id(id: String) -> Dictionary:
	for t: Dictionary in LISTA:
		if str(t["id"]) == id:
			return t
	return {}


## il nemico con taglia e' stato abbattuto (chiamato da enemy_died): premio unico
static func riscossa(m, e) -> void:
	var id := str(e.sref.get("taglia", ""))
	var fat := fatte(m)
	if id == "" or fat.has(id):
		return
	fat[id] = true
	var t := da_id(id)
	var tier: int = int(Game.BIO[int(t.get("bi", 1))]["tier"])
	m.say("TAGLIA RISCOSSA: %s" % str(t.get("nome", "")))
	m.snd("level")
	Journal.note(m, "LA TAGLIA", "%s: %s" % [str(t.get("nome", "")), str(t.get("testo", ""))])
	m.drop(e.position, "soul", 400 + 250 * tier)
	m.drop_relic(e.position + Vector2(0, 10))
	var w := Rpg.make_weapon(clampi(1 + tier / 2, 1, Rpg.RARITY.size() - 1))
	m.drop_loot(e.position + Vector2(10, 6), w)


## voci del diario: le taglie ancora aperte, col livello consigliato (rosso se e' molto sopra il tuo non e' segnalato: solo il numero)
static func voci(m) -> Array:
	var out: Array = []
	if m.area != "world":
		return out
	var fat := fatte(m)
	for t: Dictionary in LISTA:
		if fat.has(str(t["id"])) or Vector2(posizioni.get(str(t["id"]), Vector2.ZERO)) == Vector2.ZERO:
			continue
		out.append({"id": str(t["id"]), "nome": "TAGLIA: " + str(t["nome"]),
			"testo": "%s  LIVELLO CONSIGLIATO %d%s" % [str(t["testo"]), liv_taglia(t), Journal._distanza(m, posizioni[str(t["id"])])]})
	return out
