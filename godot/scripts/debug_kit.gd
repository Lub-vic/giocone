class_name DebugKit
extends RefCounted
## Menu debug: saltando a un capitolo o a una tappa, l'eroe ha quello che avrebbe avuto arrivandoci giocando (livello,
## arma, reliquie, doni, custodi battuti, scene gia' viste). Senza, ci si ferma alla prima porta.

const LIVELLI := {"a1": 6, "a2": 8, "a3": 10, "a4": 13, "a5": 16}      # il minimo all'inizio di ogni atto
const ATTRIBUTI := ["for", "vig", "des", "res", "int", "fort"]
const RELIQUIE := ["pietra", "brace", "catena", "lanterna", "moneta"]


## una tappa degli atti: `want` e' il suo indice in Campaign.list()
static func tappa(m, want: int) -> void:
	var list: Array = Campaign.list()
	want = clampi(want, 0, list.size() - 1)
	var id := str(list[want]["id"])
	var atto := id.get_slice("_", 0)

	# cio' che danno solo le tappe: si toglie e si ridA' in base a dove si arriva (anche tornando indietro)
	for k: String in [Rewind.KEY, "pelle_di_pietra", Campaign.GRAPPLE, SealOne.VISOR, RampinoStoria.DOVUTO]:
		m.persist.erase(k)
	# anche i custodi delle tappe: chi torna indietro li ritrova al loro posto
	for s: Dictionary in list:
		for b: String in s.get("custodi", []):
			m.persist["bosses"].erase(b)
		m.persist["bosses"].erase(str(s.get("sigillo", "")))

	var reliquie := 0
	var arma := 2
	for i in want:
		var s: Dictionary = list[i]
		m.player.add_souls(int(s.get("anime", 0)))
		reliquie += int(s.get("reliquie", 0))
		arma = maxi(arma, int(s.get("arma", 0)))
		match str(s.get("dono", "")):
			"riavvolgimento":
				m.persist[Rewind.KEY] = true
				Rewind.charge = 1.0
			"pietra":
				m.persist["pelle_di_pietra"] = true
			"rampino":
				m.persist[Campaign.GRAPPLE] = true
		if str(s.get("sigillo", "")) != "":
			m.persist["bosses"][str(s["sigillo"])] = true
		for b: String in s.get("custodi", []):
			m.persist["bosses"][b] = true
		if str(s.get("tipo", "")) == "visore":
			m.persist[SealOne.VISOR] = true
	var sigilli := 0
	for b: String in ["boss_wraith", "boss_gargoyle", "boss_forge"]:
		sigilli += 1 if m.persist["bosses"].has(b) else 0
	m.guardians = sigilli

	livello(m, int(LIVELLI.get(atto, 8)))
	corredo(m, arma, mini(reliquie + 1, RELIQUIE.size()))

	# le scene gia' viste (la svolta di Kurt da' anche l'incantesimo dei caduti)
	var f: Dictionary = Story.flags(m)
	for k: String in [Story.ESCAPE_INTRO, W3DCine.FLAG]:
		f[k] = true
	var indice := func(t: String) -> int: return list.find(Campaign.find(t))
	for r: Array in [["a2_cimitero", BufereCine.FLAG], ["a3_anziano", SvoltaCine.FLAG]]:
		# dal menu debug IL CIMITERO comincia come in partita: con le Bufere ancora da vedere
		if want > int(indice.call(str(r[0]))) or (want == int(indice.call(str(r[0]))) and str(r[0]) != "a2_cimitero"):
			f[str(r[1])] = true
		else:
			f.erase(str(r[1]))
	if m.persist.has(Campaign.GRAPPLE):
		f[RampinoCine.FLAG] = true


## sale fino al livello chiesto spargendo i punti fra gli attributi (non scende mai)
static func livello(m, lv: int) -> void:
	while m.player.lv < lv:
		for k in ATTRIBUTI.size():
			var id: String = ATTRIBUTI[(m.player.lv + k) % ATTRIBUTI.size()]
			if m.player.a(id) < Stats.MAXV:
				m.player.attr[id] = m.player.a(id) + 1
				break
		m.player.lv += 1
	m.player.ensure_slot3()


static func corredo(m, rarita: int, reliquie: int) -> void:
	var p: Player = m.player
	var w: Variant = p.wslots[p.wcur]
	if w == null or int(w["r"]) < rarita:
		p.wslots[p.wcur] = Rpg.make_weapon(rarita, str(Rpg.CLASSES[p.cls]["weapon"]))
	for i in reliquie:
		if p.relic_own(RELIQUIE[i]) == 0:
			m.relic_gain(RELIQUIE[i], 1)
	p.apply_stats()
	p.refresh_weapon()
	p.update_wspr()
	p.hp = p.max_hp
	p.st = p.max_st
	p.mana = p.max_mana
	p.flasks = p.max_flasks
	p.chrono = Chrono.MAX_E
