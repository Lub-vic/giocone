class_name Guida
extends RefCounted
## Citazioni dalla "Guida galattica per autostoppisti" dentro il mondo:
##  - la SCRITTA "NON ANDARE NEL PANICO" (lastre in giro, NPCS "scritta"): si legge con E, ogni volta una nota diversa;
##  - PENSIERO PROFONDO (NPCS "pensiero"): enigma a risposta multipla, la risposta giusta e' 42. Si risolve una volta
##    sola (premio: anime e una reliquia); gli errori fanno ridere e si puo' riprovare. Usa il dialogo del gioco
##    (main.dlg con qs "enigma42"; main.dialog_confirm chiama Guida.answer).

const DONE_KEY := "pensiero42"
const SIGN_LINES := [
	"SULLA LASTRA, IN GROSSE LETTERE AMICHEVOLI: NON ANDARE NEL PANICO.",
	"LA SCRITTA E' ANCORA LI'. SEMPRE AMICHEVOLE. FIN TROPPO.",
	"NON ANDARE NEL PANICO. SOTTO, PIU' PICCOLO: 'SE PROPRIO DEVI, FALLO IN ORDINE'.",
	"NON ANDARE NEL PANICO. HA FUNZIONATO FINORA. PROBABILMENTE.",
	"QUALCUNO HA AGGIUNTO UNA FRECCIA CON SCRITTO 'TU SEI QUI'. NON AIUTA.",
	"UN ASCIUGAMANO E' IL PIU' UTILE DEGLI OGGETTI. LA LASTRA NON LO DICE, MA LO PENSA.",
]
const QUESTION := "SONO PENSIERO PROFONDO, IL SECONDO COMPUTER PIU' POTENTE DELL'UNIVERSO. HO PENSATO PER SETTE MILIONI E MEZZO DI ANNI. CHIEDI: QUAL E' LA RISPOSTA ALLA DOMANDA FONDAMENTALE SULLA VITA, L'UNIVERSO E TUTTO QUANTO?"
const DECOYS := ["6 X 9", "7", "0", "108", "88", "13", "1,21", "NESSUNA", "PIZZA"]
const WRONG := [
	"NO. E CI HO PENSATO MOLTO, PER DIRTELO.",
	"SBAGLIATO. NON ANDARE NEL PANICO, RIPROVA.",
	"ASSURDAMENTE LONTANO. MA CAPISCO LO SFORZO.",
	"QUESTA E' UNA RISPOSTA, SI'. NON QUELLA GIUSTA.",
	"INTERESSANTE. E COMPLETAMENTE SBAGLIATO.",
]
const MAX_TRIES := 3


## la scritta: E vicino alla lastra
static func read_sign(m) -> void:
	var st: Dictionary = m.persist.get("npc", {})
	m.persist["npc"] = st
	var n: int = int(st.get("scritta_n", 0))
	st["scritta_n"] = n + 1
	m.snd("page")
	m.popup(m.player.position + Vector2(0, -34), "NON ANDARE NEL PANICO", Color(1.0, 0.85, 0.3))
	m.say(str(SIGN_LINES[n % SIGN_LINES.size()]))


## E vicino a Pensiero Profondo
static func open(m) -> void:
	if m.persist["opened"].has(DONE_KEY):
		m.say("PENSIERO PROFONDO: HO GIA' RISPOSTO. ORA CERCA LA DOMANDA. SARA' PIU' DIFFICILE.")
		return
	_ask(m, QUESTION, 0)


static func _ask(m, text: String, tries: int) -> void:
	var opts: Array = ["42"]
	var pool: Array = DECOYS.duplicate()
	pool.shuffle()
	opts.append(pool[0])
	opts.append(pool[1])
	opts.shuffle()
	m.dlg = {"v": null, "head": "PENSIERO PROFONDO  (COMPUTER)", "text": text, "opts": opts, "sel": 0, "qs": "enigma42", "qid": "", "tries": tries}
	m.snd("page")
	m.state = "dialog"


## la risposta scelta; true = il dialogo si chiude
static func answer(m, sel: int) -> bool:
	var opts: Array = m.dlg["opts"]
	var pick := str(opts[clampi(sel, 0, opts.size() - 1)])
	var tries: int = int(m.dlg.get("tries", 0)) + 1
	if pick == "42":
		m.persist["opened"][DONE_KEY] = true
		m.player.add_souls(420)
		m.drop_relic(m.player.position + Vector2(0, 14))
		m.snd("level")
		m.burst(m.player.position, Color(0.5, 0.85, 1.0), 40, 90.0, 0.8)
		m.popup(m.player.position + Vector2(0, -26), "+420 ISTANTI", Color(0.6, 1.0, 0.85))
		m.say("PENSIERO PROFONDO: ESATTO. ORA BASTA SOLO CAPIRE LA DOMANDA. (PREMIO: 420 ISTANTI E UN OGGETTO RARO)")
		m.save_game()
		return true
	if tries >= MAX_TRIES:
		m.say("PENSIERO PROFONDO: TORNA TRA SETTE MILIONI E MEZZO DI ANNI. O QUANDO VUOI. NON HO FRETTA.")
		return true
	var reply := str(WRONG[randi() % WRONG.size()])
	if pick == "6 X 9":
		reply = "IN BASE 13 SAREBBE GIUSTO. PURTROPPO QUI SIAMO IN BASE 10. O NO? RIPROVA."
	_ask(m, reply, tries)
	return false
