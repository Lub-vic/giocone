extends SceneTree
## Prova della notte che si ripete: Godot_console --headless --path godot -s res://scripts/notte_test.gd
## Risolve l'enigma con orari veri, prova ogni falsa soluzione, il salvataggio, gli indizi. Esce con 1 se qualcosa non va.

const Notte := preload("res://scripts/notte_impiccato.gd")
var errori := 0


func check(ok: bool, cosa: String) -> void:
	if not ok:
		errori += 1
	print("  ok   " if ok else "  ROTTO ", cosa)


## lascia passare il tempo a fotogrammi, come nel gioco
func fino(n, sec: float) -> void:
	while n.t < sec and n.finita == "":
		n.passa(1.0 / 60.0)


func lavora(n, scaccia := true) -> void:
	for i in 60 * 70:
		if not n.lavora(1.0 / 60.0):
			return
		if scaccia:
			n.scaccia()
		n.passa(1.0 / 60.0)


## una partita che sa gia' tutto, all'inizio di una notte nuova
func esperto(seme := 7):
	var n = Notte.new({}, seme)
	for k in ["simboli", "lettera"]:
		n.impara(k)
	fino(n, 999)
	n.ricomincia()
	return n


func _initialize() -> void:
	print("NOTTE: chi non sa niente")
	var n = Notte.new({}, 1)
	check(n.t == 180.0, "la prima notte comincia dal fulmine")
	check(not n.puo("tre_secondi", "gabbia"), "la prima notte non si ottiene la combinazione")
	n.fai("corpo", "quercia")
	check(not n.sa.has("lettera"), "ne' la lettera")
	fino(n, 999)
	check(n.finita == "botola", "a mezzanotte la botola")
	n.ricomincia()
	check(n.notte == 2 and n.t == 0.0 and n.finita == "", "si riparte dalle 23:00")

	print("NOTTE: seconda e terza, imparando")
	check(not n.puo("cassetto", "banco"), "col giudice al banco il cassetto non si tocca")
	fino(n, 61)
	n.fai("cassetto", "banco")
	check(not n.lancetta and n.inceppato, "a caso il cassetto si inceppa")
	n.fai("tre_secondi", "gabbia")
	n.fai("cassetto", "banco")
	check(not n.lancetta, "inceppato resta chiuso per questa notte")
	check(not n.puo("agnese", "quercia"), "la lettera non si puo' dire senza averla letta")
	fino(n, 181)
	n.fai("corpo", "quercia")
	fino(n, 241)
	check(not n.fai("torre", "torre"), "senza pezzi l'orologio non si ripara")
	fino(n, 999)
	n.ricomincia()
	check(not n.lancetta and not n.chiave and n.sa.has("simboli") and n.sa.has("lettera"), "gli oggetti tornano, le cose imparate restano")
	var copia = Notte.new(JSON.parse_string(JSON.stringify(n.salva())), 99)
	check(copia.notte == 3 and copia.combinazione == n.combinazione and copia.sa.has("lettera"), "salva e carica")
	n.fai("agnese", "quercia")
	fino(n, 61)
	n.fai("cassetto", "banco")
	check(n.lancetta and n.chiave, "lancetta e chiave nella stessa notte")
	fino(n, 200)
	check(n.boscaiolo == "salvo", "il boscaiolo avvisato si salva")
	check(not n.puo("torre", "torre"), "prima dei lupi la torre e' sorvegliata")
	fino(n, 241)
	check(n.fai("torre", "torre"), "coi lupi si sale")
	lavora(n)
	check(n.orologio and n.t < n.ora("boia_torna"), "orologio riparato alle " + n.quadrante())
	fino(n, 999)
	check(n.vinta and n.notte == 3, "la mezzanotte arriva: risolta alla terza notte")
	n.ricomincia()
	check(n.notte == 3, "vinta, la notte non si ripete piu'")

	print("NOTTE: false soluzioni")
	n = esperto()
	n.fai("gabbia", "gabbia")
	fino(n, 999)
	check(n.finita == "gabbia" and not n.vinta, "liberare l'orologiaio non basta")
	n.ricomincia()
	fino(n, 301)
	n.fai("corda", "patibolo")
	fino(n, 999)
	check(n.finita == "corda" and not n.vinta, "tagliare la corda non basta")
	n.ricomincia()
	fino(n, 241)
	n.fai("cappuccio", "lupi")
	check(not n.puo("torre", "torre"), "colpito il boia, la torre ne ha un altro")
	fino(n, 999)
	check(n.finita == "cappuccio" and not n.vinta, "uccidere il boia non basta")
	n.ricomincia()
	n.fai("bosco", "bosco")
	check(n.finita == "bosco", "scappare riporta qui")
	n.ricomincia()
	n.preso_dal_boia()
	check(n.finita == "boia", "il boia chiude la notte")

	print("NOTTE: tardi, corvi, panchina, indizi")
	n = esperto()
	n.fai("agnese", "quercia")
	fino(n, 61)
	n.fai("cassetto", "banco")
	fino(n, 290)
	n.fai("torre", "torre")
	lavora(n)
	check(n.finita == "boia" and not n.orologio, "chi comincia tardi trova il boia")
	n = esperto()
	n.fai("agnese", "quercia")
	fino(n, 61)
	n.fai("cassetto", "banco")
	fino(n, 241)
	n.fai("torre", "torre")
	lavora(n, false)
	check(not n.orologio, "senza scacciare i corvi non si finisce")
	n = esperto()
	for i in 5:
		n.fai("panchina", "panchina")
	check(n.t == n.ora("boia_torna"), "la panchina va da un rintocco all'altro")
	n.fai("panchina", "panchina")
	check(n.finita == "botola", "l'ultimo e' la mezzanotte")
	n = Notte.new({}, 3)
	var primo := 0
	for i in 8:
		if primo == 0 and n.pensiero() != "":
			primo = n.notte
		fino(n, 999)
		n.ricomincia()
	check(primo > 0, "chi resta fermo riceve un indizio (notte %d)" % primo)
	print("NOTTE TUTTO OK" if errori == 0 else "NOTTE: %d PROBLEMI" % errori)
	quit(1 if errori > 0 else 0)
