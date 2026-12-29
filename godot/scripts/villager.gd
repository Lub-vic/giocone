class_name Villager
extends Node2D
## Abitante di un insediamento: di giorno lavora e passeggia per il paese, la sera rientra dalla porta di casa sua e la
## mattina ne esce. Case, posti, strade e porte: paese_vivo.gd

const M_NAMES := ["OSWIN", "EDRIC", "GARETH", "TOMAS", "CEDRIC", "MAREK", "LEOFRIC", "ALDRIC", "BERTRAM", "HUGO"]
const F_NAMES := ["MARGOT", "HILDA", "BRYNN", "ALDA", "ROWENA", "ISOLDE", "WYNN", "EDITH", "MAUD", "GISELA"]
const K_NAMES := ["PIP", "NELL", "TOBY", "LIA", "FINN", "MIA"]

# ruolo -> sprite, genere, scala, titolo, battute proprie
const ROLES := {
	"contadino": {"spr": "villager_a", "g": "m", "sc": 1.0, "t": "CONTADINO", "lines": [
		"IL GRANO NON CRESCE PIU'. SOLO LE ERBACCE.", "HO LASCIATO UNA BOTTE NELLA CASA VICINO AL POZZO.", "SE TROVI UN FORZIERE NEI CAMPI, NON LASCIARLO LI'."]},
	"contadina": {"spr": "villager_b", "g": "f", "sc": 1.0, "t": "CONTADINA", "lines": [
		"MIO MARITO SI E' ADDENTRATO NEL BOSCO E NON E' PIU' TORNATO.", "LE CASE VUOTE SONO PIENE DI ROBA... E DI TOPI.", "LA PIAZZA ERA PIENA DI VITA, UNA VOLTA."]},
	"anziano": {"spr": "villager_c", "g": "m", "sc": 1.0, "t": "ANZIANO", "lines": [
		"MIO NONNO DICEVA: IL SIGNORE SENZA NOME DORME SOTTO LA CATTEDRALE.", "TRE CUSTODI TENGONO CHIUSA LA SUA CRIPTA: CIMITERO, CATTEDRALE E FORGE.", "CHI SI FA SORPRENDERE DAL BUIO, NON RIVEDE L'ALBA."]},
	"fabbro": {"spr": "smith", "g": "m", "sc": 1.0, "t": "FABBRO", "lines": [
		"UN'ARMA RARA VALE PIU' DI UNA CORAZZA. CERCA NEI FORZIERI DELLE ROVINE.", "COLPISCI DOPO CHE IL NEMICO HA ATTACCATO: E' QUANDO E' SCOPERTO.", "LE FONDERIE A EST SONO ANCORA ACCESE. QUALCOSA LE ALIMENTA."]},
	"guardia": {"spr": "guard", "g": "m", "sc": 1.0, "t": "GUARDIA", "lines": [
		"GLI SCHELETRI ATTACCANO IN COPPIA: PARA CON C O ROTOLA.", "I LUPI TI ACCERCHIANO. NON FARTI CIRCONDARE.", "SE VEDI UN CERCHIO ROSSO PER TERRA, SPOSTATI SUBITO.", "I FALCIATORI APPAIONO ALLE SPALLE. GUARDATI SEMPRE INTORNO."]},
	"monaco": {"spr": "monk", "g": "m", "sc": 1.0, "t": "MONACO", "lines": [
		"GLI ISTANTI CHE RACCOGLI SONO TEMPO RUBATO A CHI E' CADUTO. USALI PER CRESCERE.", "I CAMPIONI LASCIANO A VOLTE UNO SPIRITO LEGATO: PUOI EVOCARLO UNA VOLTA.", "NEL CHIOSTRO DEI SILENZI RIPOSA UNA CHIAVE ANTICA."]},
	"bambino": {"spr": "villager_b", "g": "k", "sc": 0.72, "t": "BAMBINO", "lines": [
		"HO VISTO UN CERVO VERO! TU L'HAI VISTO?", "I MOSTRI NELLE CASE SONO TUTTI NELLE VECCHIE CASE VUOTE, NON IN QUELLE DOVE ABITIAMO!", "MI HANNO DETTO DI NON ANDARE AL CIMITERO. CI VADO LO STESSO."]},
	"cacciatore": {"spr": "hunter", "g": "m", "sc": 0.95, "t": "CACCIATORE", "lines": [
		"I CERVI FUGGONO. USA L'ARCO, O COLPISCILI ALLE SPALLE.", "DI NOTTE LE VOLPI ESCONO. SONO FURBE.", "UN CORVO CHE SI ALZA IN VOLO SEGNALA UN PERICOLO."]},
	# ECHI DEL CRONOTONE (echoes.gd): restano nel mondo, non rientrano mai a casa, parlano con la Guida galattica in tasca
	"eco_tron": {"spr": "villager_a", "g": "m", "sc": 1.0, "t": "ECO DEL CRONOTONE", "lines": [
		"IO COMBATTO PER GLI UTENTI. TU PER CHI COMBATTI? PER GLI ISTANTI? CHE ANTICO.",
		"UN MOMENTO FA ERO UNA RIGA DI CODICE. ORA HO I PIEDI. NON MI PIACE.",
		"IL TEMPO E' UN'ILLUSIONE. L'ORA DI PRANZO ANCORA DI PIU'.",
		"NON ANDARE NEL PANICO. E' SOLO UNA SIMULAZIONE. PROBABILMENTE.",
		"LA RISPOSTA E' 42. LA DOMANDA E' ANCORA IN ELABORAZIONE.",
		"HAI UN ASCIUGAMANO? NEL MIO MONDO SERVE PIU' DEL DISCO."]},
	"eco_tron_r": {"spr": "villager_a", "g": "m", "sc": 1.0, "t": "ECO DEL CRONOTONE", "lines": [
		"NON FIDARTI DEL PROGRAMMA CELESTE. HA UN SORRISO TROPPO LINEARE.",
		"HO FATTO UN GIRO IN MOTO DI LUCE: ERO IN ANTICIPO DI SEI SECOLI.",
		"SE VEDI UNA MUCCA CHE SI LAMENTA, E' UN VOGON. NON AIUTARLA.",
		"IL MIO CIRCUITO FA UN PO' MALE. MARVIN DICE CHE E' NORMALE.",
		"LA VITA, L'UNIVERSO E TUTTO: NON ANDARE NEL PANICO, PIUTTOSTO FUGGI."]},
	"eco_tron_g": {"spr": "villager_a", "g": "m", "sc": 1.0, "t": "ECO DEL CRONOTONE", "lines": [
		"HO PERSO IL DISCO. SE LO TROVI E' SOLO UN PIATTO, ORMAI.",
		"QUI IL CIELO E' PROPRIO COME QUELLO SENZA PIXEL. PERO' NON CI SONO LE GRIGLIE.",
		"SONO STATO CANCELLATO PIU' VOLTE. LA PRIMA E' STATA LA PIU' PULITA.",
		"UN ECO E' UN POSTO IN CUI IL TEMPO SI E' DIMENTICATO DI SE' STESSO.",
		"QUANTI ECHI CI SONO? NON SO. CHIEDI AL CRONOTONE. NON RISPONDERA'."]},
	"eco_marvin": {"spr": "villager_c", "g": "m", "sc": 0.9, "t": "ECO DEL CRONOTONE", "lines": [
		"HO UN CERVELLO GRANDE COME UN PIANETA E MI CHIEDONO DI STARE IN UN PRATO.",
		"NON FATE CASO A ME. NESSUNO LO FA.",
		"HO UN DOLORE ATROCE A TUTTI I DIODI DEL LATO SINISTRO.",
		"LA VITA? NON PARLIAMONE. NON FINGETE DI ESSERE ENTUSIASTI.",
		"SO COSA STATE PER CHIEDERMI: E' ASSURDAMENTE FACILE. DEPRIMENTE.",
		"HO PARLATO CON UNA PORTA, UNA VOLTA. ERA PIU' FELICE DI ME. CHE VERGOGNA.",
		"VI DIREI CHE E' UN PIACERE. MA NON MENTO COSI' BENE."]},
	"eco_vogon": {"spr": "guard", "g": "m", "sc": 1.2, "t": "ECO DEL CRONOTONE", "lines": [
		"RESISTERE E' INUTILE. COMPILATE IL MODULO 27B/6, IN TRIPLICE COPIA.",
		"VI LEGGO UNA POESIA: 'O ORRENDO GROPPO DI GELATINA VERDE...' CONTINUA, MA PEGGIORA.",
		"IL PIANO DI DEMOLIZIONE ERA ESPOSTO DA CINQUANT'ANNI. DOVE? IN UNA CANTINA, SENZA LUCE.",
		"NON CAPITE LA POESIA? E' PERCHE' E' BELLISSIMA. CIOE' ORRIBILE.",
		"QUESTO E' UN ARRESTO. CIOE' UNA CONVERSAZIONE. CIOE' UNA PRATICA.",
		"IL PESCE BABELE? SI INFILA NELL'ORECCHIO. NON FATELO, E' UN CONSIGLIO.",
		"LE BUROCRAZIE SONO LA PIU' ANTICA ARTE DELL'UNIVERSO. DOPO LA POESIA."]},
}

const LINES := {
	0: [
		"NON AVVENTURARTI NEL BOSCO DI NOTTE: LI' VIVE CHI NON TORNA.",
		"IL CANCELLO SUL PONTE, A EST, SI APRE SOLO QUANDO CADE IL CUSTODE DEL CIMITERO.",
		"DICONO CHE UN VECCHIO ARCHIVIO NELLA PALUDE CONSERVI TOMI PROIBITI... MA E' CHIUSO A CHIAVE.",
		"HO VISTO DELLE SCALE SOTTO LE RADICI, NEL BOSCO. NON CI SONO SCESO.",
		"AL SANATORIO SI ENTRA SOLO CON UNA LEVA, LAGGIU' NELLE FONDERIE.",
		"LA CAMPANA NELLA PIAZZA RICHIAMA I CONDANNATI. SUONALA SOLO SE SEI PRONTO.",
		"QUANDO PIOVE I MORTI SI AGITANO. STAI ATTENTO.",
		"UN TEMPO QUESTA VALLE CANTAVA. ORA C'E' SOLO CENERE.",
	],
	2: [
		"I CERVI SI FIDANO POCO. CHI LI CACCIA CERCA LA CARNE... E IL TEMPO.",
		"L'ALBERO DEGLI IMPICCATI E' LA' IN FONDO. I CORVI LO SANNO.",
		"UNA LAMPADA ACCESA TIENE LONTANI I LUPI, A VOLTE.",
	],
	3: [
		"IN PALUDE LE LANTERNE NON SONO MAI QUELLO CHE SEMBRANO.",
		"LE RANE CANTANO SOLO DI NOTTE. QUANDO SMETTONO, ARRIVA QUALCOSA.",
		"NON BERE L'ACQUA. NON GUARDARE LE LUCI.",
	],
	5: [
		"IL GELO CONSERVA TUTTO, ANCHE I MORTI.",
		"UNA VOLPE BIANCA MI SEGUE DA GIORNI. FORSE E' UN BUON SEGNO.",
	],
}
const NIGHT_LINES := ["E' TARDI. TORNO A CASA.", "CHIUDI BENE LA PORTA, STANOTTE."]

var main
var kind := "villager"
var nm := "OSWIN"
var role := "contadino"
var region := 0
var home_door := Vector2.ZERO
var pts: Array = []
var state := "work"
var st_t := 1.0
var goal := Vector2.ZERO
var spr: Sprite2D
var stuck_t := 0.0
var last_p := Vector2.ZERO
var radius := 4.0
var t := randf() * 10.0
var said := 0
var qid := ""
var last_qs := ""
var echo := false            # eco del Cronotone (echoes.gd): sempre in giro, mai a casa, battute a caso
var last_line := ""
# mente (village_mind.gd)
var vid := ""                # identita' stabile (area_posto): per ricordare chi e' caduto
var hp := 20.0
var max_hp := 20.0
var dead := false
var fear := 0.0
var threat: Enemy = null
var brucia := Vector2.ZERO      # il fuoco che sta spegnendo (stato "spegni")
var scan_t := 0.0
var atk_cd := 0.0
var calm_t := 0.0
var post := Vector2.ZERO     # il posto assegnato durante l'assalto al fienile
var hurt_flash := 0.0
# casa e strade (paese_vivo.gd)
var porta := {}                    # la porta di casa sua; vuota finche' il paese non e' pronto
var via := PackedVector2Array()    # punti ancora da percorrere
var via_meta := Vector2.INF        # per quale meta e' stata calcolata
var fermo_t := 0.0                 # da quanto non avanza
var guarda := Vector2.ZERO         # da fermo: verso dove (lo legge la vista 3D)
var rialzo := 0.0                  # celle: sale sul gradino della porta
# urti con gli altri paesani (paesani_urti.gd)
var lato := 0.0                    # da che parte sta girando attorno a qualcuno
var urto_t := 0.0                  # da quanto qualcuno gli sbarra la strada
var giro_t := 0.0                  # attesa prima di cercare di nuovo un'altra strada
var intoppo_t := 0.0               # da quanto, rincasando, non riesce a passare
var rifugio := Vector2.INF         # dove si scansa per lasciar passare
var rifugio_t := 0.0
var stretto_t := 0.0               # > 0: si stringe per passare


func setup(m, role_id: String, pos: Vector2, door: Vector2, points: Array, reg: int) -> void:
	main = m
	role = role_id
	var rd: Dictionary = ROLES[role_id]
	position = pos
	home_door = door
	pts = points
	region = reg
	var names: Array = M_NAMES if rd["g"] == "m" else (F_NAMES if rd["g"] == "f" else K_NAMES)
	nm = names[absi(hash(vid) if vid != "" else randi()) % names.size()]
	max_hp = float(VillageMind.traits(role_id)["hp"])
	hp = max_hp
	spr = Sprite2D.new()
	spr.texture = Game.tex(str(rd["spr"]))
	spr.offset = Vector2(0, -8)
	spr.scale = Vector2.ONE * float(rd["sc"])
	# abiti leggermente diversi per ognuno
	spr.modulate = Color.WHITE.lerp(Color.from_hsv(randf(), 0.55, 1.0), 0.28 if role_id != "guardia" else 0.1)
	add_child(spr)
	st_t = randf_range(0.5, 4.0)
	last_p = pos


func _draw() -> void:
	draw_set_transform(Vector2(0, 1), 0.0, Vector2(1, 0.4))
	draw_circle(Vector2.ZERO, 6.0, Color(0, 0, 0, 0.45))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if greet_t > 0.0:      # la mano alzata (saluto militare per la guardia)
		var hx := 5.0 if not spr.flip_h else -6.0
		var hy := -19.0 if role == "guardia" else -22.0 - absf(sin(greet_t * 9.0)) * 2.0
		draw_rect(Rect2(hx, hy, 2, 5), Color(0.95, 0.8, 0.65))
		if role == "guardia":
			draw_rect(Rect2(hx - 2, hy - 1, 5, 2), Color(0.75, 0.75, 0.8))
	var qs := last_qs
	if qs == "new" or qs == "ready":
		var col := Color(1.0, 0.85, 0.3) if qs == "new" else Color(0.5, 1.0, 0.6)
		var by := -26.0 + sin(t * 4.0) * 1.5
		draw_rect(Rect2(-1, by, 2, 5), col)
		draw_rect(Rect2(-1, by + 7, 2, 2), col)
		if qs == "ready":
			draw_rect(Rect2(1, by - 1, 2, 1), col)
			draw_rect(Rect2(3, by, 1, 2), col)


func _process(dt: float) -> void:
	if main.state != "play":
		return
	var prima := position
	_vive(dt)
	PaesaniUrti.urta(self, prima, dt)


func _vive(dt: float) -> void:
	t += dt
	if qid != "":
		var qs: String = main.quest_state(qid)
		if qs == "new" and Story.urgent(main):
			qs = ""      # niente segno di incarico mentre si combatte
		if qs != last_qs or qs == "new" or qs == "ready":
			last_qs = qs
			queue_redraw()
	var light: float = main.day_light()
	if Campaign.sheltering(main) and not VillageMind.defends(main, self):      # i morti marciano sul paese: in casa tutti tranne chi combatte
		if state in ["work", "flee", "fight", "post", "spegni"]:
			state = "home"
			stuck_t = 0.0
		elif state == "inside":
			visible = false
			return
	if _mind(dt):
		return
	match state:
		"attesa":
			visible = false      # il paese non e' ancora stato guardato: lo mette in scena PaeseVivo
		"work":
			visible = true
			_greet(dt)
			if greet_t > 0.0:
				return
			if echo:
				_echo(dt)
				return
			if PaeseVivo.a_letto(main, self):
				state = "home"
				goal = Vector2.ZERO
				stuck_t = 0.0
				return
			if goal != Vector2.ZERO:
				if _walk(dt, 1.5 if role == "bambino" else 1.0):
					goal = Vector2.ZERO
					st_t = randf_range(3.0, 9.0) if role == "bambino" else randf_range(9.0, 30.0)
					guarda = Vector2.from_angle(randf() * TAU)
				return
			spr.offset.y = -8.0 + sin(t * 2.0) * 0.5
			st_t -= dt
			_volgiti(dt)
			if st_t <= 0.0:
				st_t = 3.0
				var p := PaeseVivo.chi_parla(main, self) if randf() < 0.3 else Vector2.INF
				if p == Vector2.INF:
					p = PaeseVivo.posto(main, self)
				if p != Vector2.INF:
					goal = p
		"home":
			_rincasa(dt, 1.15)
		"entra":
			_soglia(dt, true)
		"esce":
			_soglia(dt, false)
		"inside":
			visible = false
			st_t -= dt
			if st_t <= 0.0 and not porta.is_empty() and not PaeseVivo.a_letto(main, self):
				_esci()
			elif PaeseVivo.a_letto(main, self):
				st_t = maxf(st_t, randf_range(0.0, 25.0))      # al mattino escono scaglionati


## gli echi del Cronotone girano attorno a dove sono comparsi, come sempre
func _echo(dt: float) -> void:
	st_t -= dt
	if goal == Vector2.ZERO or position.distance_to(goal) < 4.0:
		if st_t <= 0.0 and not pts.is_empty():
			goal = pts[randi() % pts.size()]
			st_t = randf_range(2.0, 6.0)
		else:
			spr.offset.y = -8.0 + sin(t * 2.0) * 0.5
	else:
		_walk(dt)
		if stuck_t > 2.5:
			stuck_t = 0.0
			goal = Vector2.ZERO
			st_t = 0.5


## da fermo si gira verso chi gli sta accanto, se no si guarda intorno
var _volgi_t := 0.0


func _volgiti(dt: float) -> void:
	_volgi_t -= dt
	if _volgi_t > 0.0:
		return
	_volgi_t = randf_range(0.8, 1.6)
	var bd := 1e9
	var con: Villager = null
	for o: Villager in main.villagers:
		if o != self and is_instance_valid(o) and o.visible and o.position.distance_to(position) < minf(bd, PaesaniUrti.distanza(self, o) + 12.0):
			bd = o.position.distance_to(position)
			con = o
	if con != null:
		guarda = con.position - position
	elif randf() < 0.2:
		guarda = guarda.rotated(randf_range(-1.4, 1.4)) if guarda != Vector2.ZERO else Vector2.from_angle(randf() * TAU)


## verso casa: fino davanti alla porta, poi si entra
func _rincasa(dt: float, mult: float) -> void:
	if porta.is_empty():
		if main.player == null or position.distance_to(main.player.position) > PaeseVivo.LONTANO:
			state = "inside"
			visible = false
		return      # niente casa: resta dov'e', non sparisce davanti a tutti
	visible = true
	if rifugio != Vector2.INF:      # lascia passare qualcuno, poi riprende
		rifugio_t -= dt
		goal = rifugio
		if rifugio_t > 0.0 and not _walk(dt, mult):
			return
		if rifugio_t <= 0.0:
			rifugio = Vector2.INF
		return
	goal = home_door
	if PaesaniUrti.aspetta(self):
		guarda = home_door - position
		spr.offset.y = -8.0 + sin(t * 2.0) * 0.5
		return
	if _walk(dt, mult) or (urto_t > 1.0 and position.distance_to(home_door) < PaesaniUrti.SOGLIA):
		goal = Vector2.ZERO
		state = "entra"
		urto_t = 0.0
		intoppo_t = 0.0


func _esci() -> void:
	state = "esce"
	position = porta["dentro"]
	visible = false


## passa dalla porta: aspetta che si apra, attraversa il vano, e da dentro non si vede piu'
func _soglia(dt: float, dentro: bool) -> void:
	if porta.is_empty():
		state = "work"
		return
	var a: Vector2 = porta["dentro"] if dentro else porta["fronte"]
	if position.distance_to(main.player.position) > PaeseVivo.LONTANO:
		position = a
	else:
		guarda = (a - position)
		if (dentro or not visible) and not PaesaniUrti.soglia_libera(self, dentro):
			return      # uno alla volta
		if not PaeseVivo.apri(main, porta):
			return
		visible = true
		var passo := 24.0 * (1.7 if fear > 0.4 else 1.0) * dt
		# prima ci si mette davanti al vano, poi si va dritti
		var asse := (position - (porta["soglia"] as Vector2)).dot((porta["dir"] as Vector2).orthogonal())
		var meta := a
		if dentro and absf(asse) > 2.0 and (position - (porta["soglia"] as Vector2)).dot(porta["dir"]) > 6.0:
			meta = (porta["soglia"] as Vector2) + (porta["dir"] as Vector2) * 5.0
		elif not dentro and (position - (porta["soglia"] as Vector2)).dot(porta["dir"]) < 0.0:
			meta = (porta["soglia"] as Vector2) + (porta["dir"] as Vector2) * 5.0
		position = position.move_toward(meta, passo)
		spr.offset.y = -8.0 - absf(sin(t * 8.0)) * 0.9
	rialzo = 0.2 * (1.0 - smoothstep(2.0, 9.0, (position - (porta["soglia"] as Vector2)).dot(porta["dir"])))
	if position.distance_to(a) > 1.0:
		return
	rialzo = 0.0
	if dentro:
		state = "inside"
		visible = false
		st_t = randf_range(6.0, 14.0) if fear > 0.0 else randf_range(0.0, 25.0)
		fear *= 0.5
	else:
		state = "work"
		goal = Vector2.ZERO
		st_t = randf_range(0.0, 2.0)


## cammina verso `goal` per le strade del paese; vero quando e' arrivato
func _walk(dt: float, mult := 1.0) -> bool:
	if position.distance_to(goal) < 4.0:
		return true
	if state == "work" and PaesaniUrti.meta_occupata(self):
		return true      # c'e' gia' qualcuno: ci si ferma accanto
	if not echo and state in ["work", "home"] and main.player != null and position.distance_to(main.player.position) > PaeseVivo.LONTANO \
			and goal.distance_to(main.player.position) > PaeseVivo.LONTANO:
		position = goal      # nessuno puo' vederlo
		return true
	if via_meta.distance_to(goal) > 6.0:
		via_meta = goal
		via = PaeseVivo.strada(main, region, position, goal) if not echo else PackedVector2Array()
	while not via.is_empty() and position.distance_to(via[0]) < 3.0:
		via.remove_at(0)
	var verso := via[0] if not via.is_empty() else goal
	var to := verso - position
	var passo := 26.0 * mult * dt
	if fermo_t > 0.7 and not via.is_empty():
		position = position.move_toward(verso, passo)      # uno spigolo: il punto dopo e' libero, ci si passa accanto
	else:
		main.move_body(self, to.normalized() * minf(passo, to.length()), radius)
	spr.flip_h = to.x < 0.0
	spr.offset.y = -8.0 - abs(sin(t * 8.0)) * 0.9
	if position.distance_to(last_p) < 0.3 * passo:
		stuck_t += dt
		fermo_t += dt
	else:
		stuck_t = maxf(0.0, stuck_t - dt)
		if fermo_t <= 0.7 or via.is_empty():
			fermo_t = 0.0
		else:
			fermo_t += dt
			if fermo_t > 1.6:
				fermo_t = 0.0
	last_p = position
	if stuck_t > 1.5 and not echo and not via.is_empty():      # fuori strada: la si ricalcola da qui
		stuck_t = 0.0
		via_meta = Vector2.INF
	if stuck_t > 2.5 and state == "work" and via.is_empty():
		stuck_t = 0.0
		return true      # di qui non si passa: ci si ferma, e poi si va altrove
	return false


# ------------------------------------------------------------------ piccoli gesti
const GREET_NEAR := 46.0      # px: da qui, chi ha qualcosa da ricordare ti saluta
const GREET_EVERY := 30.0     # secondi fra un saluto e il successivo
var greet_t := 0.0
var greet_cd := 0.0


## chi sa cosa hai fatto per il villaggio ti saluta quando passi vicino: si gira verso di te e alza la mano (la guardia fa il
## saluto militare, il bambino salta); poi per un po' non ripete
func _greet(dt: float) -> void:
	greet_cd -= dt
	if greet_t > 0.0:
		greet_t -= dt
		var jump := 3.5 if role == "bambino" else 1.2
		spr.offset.y = -8.0 - absf(sin(greet_t * 9.0)) * jump
		queue_redraw()
		if greet_t <= 0.0:
			queue_redraw()
		return
	if echo or greet_cd > 0.0 or main.player == null:
		return
	var d: float = position.distance_to(main.player.position)
	if d > GREET_NEAR or deeds_done().is_empty():
		return
	greet_t = 1.3
	greet_cd = GREET_EVERY
	spr.flip_h = main.player.position.x < position.x
	main.burst(position + Vector2(0, -14), Color(1.0, 0.9, 0.55), 4, 14.0, 0.5)

# ------------------------------------------------------------------ i paesani ricordano
## I fatti compiuti, dal piu' vecchio al piu' recente: come si riconoscono (dai dati gia' salvati) e cosa dice ogni mestiere.
## "*" vale per tutti quelli che non hanno una frase propria. Chi parla racconta prima l'ultimo fatto, poi quelli prima.
const DEEDS := [
	{"id": "fienile", "key": "fienile_fine", "lines": {
		"contadina": "IL RACCOLTO E' VIVO GRAZIE A TE. IL FIENILE NON SI TOCCA PIU'.",
		"contadino": "SE NON ERI AL FIENILE, DOMANI NON AVREI PIU' UN CAMPO.",
		"guardia": "AL FIENILE TI HO VISTO. TENEVI LA LINEA MEGLIO DI NOI.",
		"bambino": "HAI SALVATO IL FIENILE! IO ERO NASCOSTO SOTTO IL FIENO E HO VISTO TUTTO!",
		"*": "IL FIENILE E' ANCORA IN PIEDI. MERITO TUO."}},
	{"id": "libero", "key": "liberazione_fine", "lines": {
		"anziano": "IL VILLAGGIO RESPIRA ANCORA. NON LO DIMENTICHEREMO, KILGORE.",
		"fabbro": "L'ENTRATA E' LIBERA. HO RIACCESO LA FORGIA PER TE.",
		"guardia": "QUANDO PASSI, IO TENGO LA PORTA APERTA. CE L'HAI FATTA, NOI NO.",
		"*": "ERAVAMO CHIUSI IN CASA. ORA SI PUO' USCIRE. GRAZIE."}},
	{"id": "orda", "step": "a2_morti", "lines": {
		"anziano": "I MORTI SONO TORNATI NELLA TERRA. L'HAI FATTO TU, CON QUEL FERRO ROTANTE.",
		"bambino": "HAI FATTO A PEZZI I MORTI CON LA SEGA! ERA BELLISSIMO. E MI SONO SPAVENTATO.",
		"guardia": "L'ORDA NON E' PASSATA. NON E' PASSATA PERCHE' C'ERI TU.",
		"*": "L'ORDA E' FINITA. MI TREMANO ANCORA LE MANI, MA SIAMO VIVI."}},
	{"id": "carro", "step": "a2_fuga", "lines": {
		"fabbro": "IL CARRO A VESPRA! HO TOCCATO IL FERRO CON LE MIE MANI. NON HO MAI VISTO UN MOTORE.",
		"bambino": "IL CARRO D'ARGENTO E' VERO! POSSO SALIRCI?",
		"*": "IL CARRO D'ARGENTO E' TORNATO. LA PROFEZIA ERA VERA."}},
	{"id": "falciatore", "boss": "boss_wraith", "lines": {
		"monaco": "NEL CIMITERO I MORTI DORMONO MEGLIO. FORSE SIAMO IN DEBITO CON TE.",
		"*": "IL FALCIATORE NON FA PIU' PAURA. ANCHE QUESTO E' MERITO TUO."}},
	{"id": "gargoyle", "boss": "boss_gargoyle", "lines": {
		"monaco": "LA GRONDAIA NON PIANGE PIU'. HAI SPEZZATO IL SUO CANTO.",
		"*": "SULLA CATTEDRALE NON SENTO PIU' IL RUMORE DI PRIMA. GRAZIE."}},
	{"id": "forge", "boss": "boss_forge", "lines": {
		"fabbro": "SHAI-HULUD DELLA FORGIA E' CADUTO NELLA SUA LAVA. LA FORGIA E' NOSTRA, DI NUOVO.",
		"*": "LA FORGIA SI E' SPENTA. QUALCUNO L'HA FATTA TACERE."}},
	{"id": "relitto", "step": "a4_relitto", "lines": {
		"fabbro": "HAI RIPARATO L'UFO CON LE TUE MANI. IO NON AVREI SAPUTO DA DOVE COMINCIARE.",
		"anziano": "IL FERRO CHE VOLA NON E' PIU' UN RELITTO. E' LA PROFEZIA.",
		"*": "SI DICE CHE IL RELITTO SIA RIPARATO. TU CHE NE DICI?"}},
]


## i fatti compiuti, dal piu' recente al piu' vecchio
func deeds_done() -> Array:
	var out: Array = []
	var cur := int(main.persist.get(Campaign.STEP, 0))
	for d: Dictionary in DEEDS:
		var done := false
		if d.has("key"):
			done = main.persist.has(str(d["key"]))
		elif d.has("step"):
			var i := Campaign.list().find(Campaign.find(str(d["step"])))
			done = i >= 0 and cur > i
		elif d.has("boss"):
			done = (main.persist.get("bosses", {}) as Dictionary).has(str(d["boss"]))
		if done:
			out.push_front(d)
	return out


## una frase che ricorda qualcosa che il giocatore ha fatto (vuota se non c'e' niente da ricordare)
func memory_line(n: int) -> String:
	var done := deeds_done()
	if done.is_empty():
		return ""
	var d: Dictionary = done[n % done.size()]
	var ls: Dictionary = d["lines"]
	return str(ls.get(role, ls.get("*", "")))

func chat_line() -> String:
	var rd: Dictionary = ROLES[role]
	var own: Array = rd["lines"]
	if echo:
		var pick := str(own[randi() % own.size()])
		for i in 4:
			if pick != last_line:
				break
			pick = str(own[randi() % own.size()])
		last_line = pick
		return pick
	var pool: Array = LINES.get(region, LINES[0])
	var ln: String
	if main.day_light() < 0.4:
		ln = NIGHT_LINES[randi() % NIGHT_LINES.size()]
	else:
		# alterna le battute del proprio mestiere e le voci della zona
		var ep: Array = Chrono.era_lines()
		if not ep.is_empty() and said % 3 == 2:
			ln = str(ep[randi() % ep.size()])   # i paesani commentano la nuova era
		else:
			ln = own[(said / 2) % own.size()] if said % 2 == 0 else pool[(said / 2) % pool.size()]
			var memo := memory_line(said / 4)      # ogni tanto, al posto della voce della zona, ricorda cosa hai fatto
			var mood := mood_line() if said % 3 == 0 else ""      # il lutto e la fiducia pesano su cio' che dicono
			if mood != "":
				ln = mood
			if memo != "" and said % 4 == 1:
				ln = memo
		said += 1
	return ln


# ------------------------------------------------------------------ mente: paura, coraggio, aiuto (village_mind.gd)


## lutto e fiducia: cio' che dicono dipende da chi e' caduto e da quanto il villaggio si fida di Kilgore ("" = niente di speciale)
func mood_line() -> String:
	var fallen: Array = (VillageMind.data(main)["morti"] as Dictionary).values()
	var tr := VillageMind.trust(main)
	if not fallen.is_empty():
		var who := str(fallen[randi() % fallen.size()])
		if tr < 0.25:
			return ["NON TI ACCUSO, KILGORE. MA %s NON TORNERA', E TU ERI LI'." % who,
				"%s ERA DEI NOSTRI. ORA DIMMI PERCHE' DOVREMMO ANCORA FIDARCI." % who,
				"ABBIAMO SEPPELLITO %d DEI NOSTRI. NON PARLARMI DI SPERANZA." % fallen.size()][randi() % 3]
		match role:
			"guardia":
				return "%s HA TENUTO LA LINEA FINO ALLA FINE. LA TERREMO ANCHE NOI." % who
			"bambino":
				return "%s NON GIOCA PIU' CON NOI. DOV'E' ANDATO?" % who
			"anziano":
				return "HO VISTO %d DEI NOSTRI CADERE. IL VILLAGGIO RICORDA I NOMI, KILGORE." % fallen.size()
			"monaco":
				return "HO DETTO UNA PREGHIERA PER %s. ANCHE SE I DEI QUI NON ASCOLTANO." % who
		return "%s NON C'E' PIU'. LA CASA E' VUOTA, ADESSO." % who
	if tr >= 0.7:
		return ["CON TE QUI VICINO CI SENTIAMO AL SICURO.", "SE SERVE UNA MANO, BASTA CHIAMARE: CI SIAMO."][randi() % 2]
	return ""


func hurt(d: float) -> void:
	if dead:
		return
	hp -= d
	hurt_flash = 0.15
	fear = 1.0
	main.burst(position + Vector2(0, -8), Color(0.8, 0.12, 0.1), 4, 24.0, 0.3)
	if hp > 0.0:
		return
	if qid != "":
		hp = 1.0      # chi ha un incarico da dare non muore: crolla ferito e si rialza
		return
	_die()


func _die() -> void:
	dead = true
	VillageMind.mark_dead(main, vid, nm)
	main.villagers.erase(self)
	main.burst(position + Vector2(0, -8), Color(0.75, 0.1, 0.1), 14, 46.0, 0.5)
	main.say("%s E' CADUTO." % nm)
	main.snd("hurt")
	queue_free()


## coraggio di adesso: mestiere, fiducia in Kilgore, non essere solo; chi e' ferito o vede un colosso ne ha meno
func _courage() -> float:
	var c := float(VillageMind.traits(role)["c"]) + 0.2 * VillageMind.trust(main)
	if main.player != null and position.distance_to(main.player.position) < 110.0:
		c += 0.2
	if hp < max_hp * 0.35:
		c -= 0.5
	if threat != null and (threat.is_boss or threat.champ):
		c -= 0.3
	return c


## guarda attorno: il nemico piu' vicino, la paura che sale o scende (anche per contagio), poi decide cosa fare
func _look() -> void:
	var best: Enemy = null
	var bd := VillageMind.SEE
	for e in main.enemies:
		if not is_instance_valid(e) or not e.awake or e.dying or e.col != null:
			continue
		var d := position.distance_to(e.position)
		if d < bd:
			bd = d
			best = e
	threat = best
	var gap := VillageMind.SEE
	if state in ["inside", "home", "entra", "esce", "attesa"]:
		fear = move_toward(fear, 0.0, 0.08)
		if state == "inside" and not porta.is_empty() and Incendio.pericolo(position, 26.0) != Vector2.INF:
			_esci()      # la casa brucia: tutti fuori
		return
	for v in main.villagers:
		if v != self and is_instance_valid(v) and v.state == "flee" and position.distance_to(v.position) < 55.0:
			fear = minf(1.0, fear + 0.2)
	if threat == null:
		# il fuoco: chi ha coraggio corre coi secchi, gli altri scappano
		var fuoco := Incendio.pericolo(position, 150.0) if state != "post" and state != "fight" else Vector2.INF
		if fuoco != Vector2.INF and _courage() + float(absi(hash(vid)) % 100) * 0.004 > 0.62:
			state = "spegni"
			brucia = fuoco
			calm_t = 0.0
			return
		if state == "spegni":
			state = "work"
			goal = Vector2.ZERO
			st_t = 1.0
		var botto := VillageMind.spavento(position) if fuoco == Vector2.INF and state != "post" and not bool(VillageMind.traits(role)["fight"]) else Vector2.INF
		if botto != Vector2.INF:
			fear = maxf(fear, 0.7)
			calm_t = 1.5
			state = "flee"
			goal = position + (position - botto).normalized().rotated(randf_range(-0.4, 0.4)) * 55.0
			return
		if fuoco != Vector2.INF and position.distance_to(fuoco) < 90.0:
			fear = 1.0
			calm_t = 0.0
			state = "flee"
			goal = position + (position - fuoco).normalized() * 70.0
			return
		fear = move_toward(fear, 0.0, 0.06)
		calm_t += 0.3
		if (state == "flee" or state == "fight") and calm_t > 3.0 and fear < 0.3:
			state = "work"
			goal = Vector2.ZERO
			st_t = 1.0
		return
	calm_t = 0.0
	fear = move_toward(fear, clampf((1.0 - bd / gap) * 1.2, 0.0, 1.0), 0.2)
	var c := _courage()
	if bool(VillageMind.traits(role)["fight"]) and fear <= c:
		state = "fight"
	elif fear > c * 0.55 or bd < 30.0:
		state = "flee"


## true se la mente comanda questo fotogramma (fugge, combatte, sta al suo posto); false: vale la giornata di sempre
func _mind(dt: float) -> bool:
	if echo or dead or main.area != "world":
		return false
	hurt_flash = maxf(0.0, hurt_flash - dt)
	spr.self_modulate = Color(3, 3, 3) if hurt_flash > 0.0 else Color.WHITE
	atk_cd -= dt
	scan_t -= dt
	if scan_t <= 0.0:
		scan_t = randf_range(0.25, 0.4)
		_look()
	var tr := VillageMind.traits(role)
	if threat == null and hp < max_hp:
		hp = minf(max_hp, hp + 0.6 * dt)
	var barn: bool = VillageMind.mobilized(main) and VillageMind.will_help(main, self) and (VillageMind.barn_on(main) or bool(tr["fight"]))
	if barn and (state == "work" or state == "post" or state == "home" or (state == "inside" and st_t <= 0.0)):
		if state == "inside":      # esce dalla porta, poi corre al suo posto
			if not porta.is_empty():
				_esci()
			return false
		if state != "post":
			visible = true
			state = "post"
			stuck_t = 0.0
			var a := float(absi(hash(vid)) % 628) / 100.0
			post = VillageMind.rally_px(main) + Vector2.from_angle(a) * ((84.0 if VillageMind.barn_on(main) else 60.0) if tr["fight"] else 72.0)
	elif not barn and state == "post":
		state = "work"
		goal = Vector2.ZERO
		st_t = 1.0
	match state:
		"flee":
			visible = true
			if is_instance_valid(threat):
				var away := (position - threat.position).normalized()
				goal = home_door if home_door.distance_to(threat.position) > 40.0 else position + away * 60.0
			_walk(dt, 1.7)
			if position.distance_to(home_door) < 8.0 and not porta.is_empty():
				state = "entra"
			return true
		"spegni":      # si avvicina quanto basta e tira secchiate
			visible = true
			var da := position - brucia
			spr.flip_h = da.x > 0.0
			if da.length() > 30.0:
				goal = brucia + da.normalized() * 24.0
				_walk(dt, 1.6)
				if stuck_t > 2.0:
					stuck_t = 0.0
					position += da.orthogonal().normalized() * 2.0
			elif atk_cd <= 0.0:
				atk_cd = randf_range(1.5, 2.2)
				main.burst(brucia + da.normalized() * 8.0, Color(0.34, 0.44, 0.52), 9, 34.0, 0.45)
				main.burst(brucia, Color(0.30, 0.31, 0.33), 5, 16.0, 0.9)
				Incendio.spegni(brucia, 10.0, 0.085)
			else:
				spr.offset.y = -8.0 - maxf(atk_cd - 1.4, 0.0) * 2.0
			return true
		"fight":
			visible = true
			if not is_instance_valid(threat) or threat.dying:
				state = "post" if barn else "work"
				goal = Vector2.ZERO
				return false
			var to := threat.position - position
			spr.flip_h = to.x < 0.0
			if to.length() > threat.radius + radius + 7.0:
				main.move_body(self, to.normalized() * 32.0 * dt, radius)
				spr.offset.y = -8.0 - absf(sin(t * 8.0)) * 0.9
			elif atk_cd <= 0.0:
				atk_cd = float(tr["rate"])
				main.burst(threat.position + Vector2(0, -8), Color(1.0, 0.85, 0.5), 3, 22.0, 0.25)
				threat.hurt(float(tr["dmg"]), to.normalized(), 30.0, false)
			return true
		"post":
			visible = true
			var fire := int(Story.flags(main).get(BarnMission.FIRE, 0)) == 1 and not bool(tr["fight"])
			var spot := BarnMission.fire_pos(main) * 16.0 + Vector2(0, 18) if fire else post
			if stuck_t > 3.0:
				post = position
				spot = position
			goal = spot
			if position.distance_to(spot) > 5.0:
				_walk(dt)
			else:
				spr.offset.y = -8.0 + sin(t * 2.0) * 0.5
			return true
	return false
