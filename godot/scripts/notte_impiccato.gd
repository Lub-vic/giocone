extends RefCounted
## LA NOTTE CHE SI RIPETE (Atto IV, l'Impiccato; progetto in NOTTE_IMPICCATO.md). Qui ci sono solo le REGOLE: orario,
## enigma, cose imparate, ritorno alle 23:00. Niente grafica e nessun legame col resto del gioco, cosi' le usano uguali il
## prototipo (notte_prototipo.gd), la prova (notte_test.gd) e, piu' avanti, la radura vera.
## Chi la usa: chiama passa(dt) quando il tempo scorre (non nei dialoghi), azioni(luogo) e fai(id), e svuota "eventi".
## Orari e testi: data/notte.json. Niente class_name finche' e' un prototipo: si carica con preload.

const PATH := "res://data/notte.json"
const LUOGHI := ["patibolo", "torre", "banco", "gabbia", "quercia", "lupi", "panchina", "bosco"]
const DA_SAPERE := ["orologio", "simboli", "lettera", "giudice", "lupi"]      # nell'ordine in cui si danno gli indizi

var dati: Dictionary = {}
var eventi: Array = []             # battute da mostrare: [chi, testo]

# --- resta da una notte all'altra (salva / carica)
var notte := 1
var sa := {}                       # cose imparate: id -> notte in cui si e' capita
var combinazione: Array = []       # i tre simboli, diversi in ogni partita
var finali_visti := {}
var ultimo_progresso := 1
var vinta := false

# --- riparte ogni notte
var t := 0.0
var finita := ""                   # come e' finita la notte ("" = in corso); chi la usa chiama poi ricomincia()
var lancetta := false
var chiave := false
var inceppato := false
var boscaiolo := "vivo"            # vivo, salvo, morto
var gabbia := false                # aperta
var corda := false                 # tagliata
var cappuccio := false             # il boia e' stato colpito: ce n'e' un altro sulla torre
var lavoro := 0.0                  # secondi di lavoro fatti sull'orologio
var orologio := false              # riparato
var corvo := -1.0                  # >= 0: secondi rimasti per scacciarlo
var _corvo_fra := 0.0


func _init(salvato := {}, seme := -1) -> void:
	dati = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	var r := RandomNumberGenerator.new()
	if seme >= 0:
		r.seed = seme
	else:
		r.randomize()
	for i in 3:
		combinazione.append(dati["simboli"][r.randi_range(0, dati["simboli"].size() - 1)])
	if not salvato.is_empty():
		carica(salvato)
	_prepara()


func ora(k: String) -> float:
	return float(dati["orari"][k])


func salva() -> Dictionary:
	return {"notte": notte, "sa": sa.duplicate(), "combinazione": combinazione.duplicate(), "finali": finali_visti.duplicate(),
		"progresso": ultimo_progresso, "vinta": vinta}


func carica(d: Dictionary) -> void:
	notte = int(d.get("notte", 1))
	sa = (d.get("sa", {}) as Dictionary).duplicate()
	combinazione = (d.get("combinazione", combinazione) as Array).duplicate()
	finali_visti = (d.get("finali", {}) as Dictionary).duplicate()
	ultimo_progresso = int(d.get("progresso", 1))
	vinta = bool(d.get("vinta", false))


func _prepara() -> void:
	t = ora("prima_notte_da") if notte == 1 else 0.0      # la prima notte comincia dal fulmine: si guarda e basta
	finita = ""
	lancetta = false
	chiave = false
	inceppato = false
	boscaiolo = "vivo"
	gabbia = false
	corda = false
	cappuccio = false
	lavoro = 0.0
	orologio = false
	corvo = -1.0
	_corvo_fra = float(dati["orologio"]["corvo_ogni"])
	_di("arrivo" if notte == 1 else "ritorno")
	if notte == 1:
		boscaiolo = "morto"
		_di("fulmine_morto")
	var p := pensiero()
	if p != "":
		eventi.append(["KILGORE", p])


## dopo una notte finita male (o la morte): di nuovo le 23:00
func ricomincia() -> void:
	if vinta:
		return
	notte += 1
	eventi.clear()
	_prepara()


func _di(k: String, valore := "") -> void:
	var b: Array = dati["battute"][k]
	eventi.append([str(b[0]), str(b[1]) % valore if valore != "" else str(b[1])])


func impara(k: String) -> void:
	if not sa.has(k):
		sa[k] = notte
		ultimo_progresso = notte


func diario() -> Array:
	var out: Array = []
	for k in dati["diario"]:
		if sa.has(k):
			var s := str(dati["diario"][k])
			out.append(s % " ".join(combinazione) if s.contains("%s") else s)
	return out


## l'indizio, detto da Kilgore a inizio notte, se da un po' non si impara niente
func pensiero() -> String:
	var fermo := notte - ultimo_progresso
	if fermo < int(dati["indizi"]["dopo_notti"]):
		return ""
	var quale := "insieme"
	for k in DA_SAPERE:
		if not sa.has(k):
			quale = k
			break
	return str(dati["pensieri"][quale][1 if fermo >= int(dati["indizi"]["chiari_dopo_notti"]) else 0])


# ------------------------------------------------------------------ dove sono tutti
func giudice() -> String:
	if t >= ora("boia_torna"):
		return "patibolo"
	return "pozzo" if t >= ora("giudice_via") and t < ora("giudice_torna") else "banco"


func boia() -> String:
	if t >= ora("lupi") and t < ora("boia_torna") and not cappuccio:
		return "lupi"
	return "torre"


func orologiaio() -> String:
	if gabbia:
		return "fuggito"
	return "patibolo" if t >= ora("boia_torna") else "gabbia"


## l'ora di storia, com'e' sull'orologio della torre
func quadrante() -> String:
	var minuti := int(t / ora("mezzanotte") * 60.0)
	return "24:00" if minuti >= 60 else "23:%02d" % minuti


# ------------------------------------------------------------------ il tempo
func passa(dt: float) -> void:
	if finita != "" or vinta:
		return
	var prima := t
	t = minf(t + dt, ora("mezzanotte"))
	if _scatta(prima, "fulmine"):
		impara("fulmine")
		if boscaiolo == "vivo":
			boscaiolo = "morto"
			_di("fulmine_morto")
		else:
			_di("fulmine_salvo")
	if _scatta(prima, "lupi"):
		impara("lupi")
		_di("lupi")
	if _scatta(prima, "boia_torna"):
		_di("corteo")
	if t >= ora("mezzanotte"):
		_mezzanotte()


func _scatta(prima: float, k: String) -> bool:
	return prima < ora(k) and t >= ora(k)


func _mezzanotte() -> void:
	if orologio:
		vinta = true
		_chiudi("vinta")
	elif gabbia:
		_chiudi("gabbia")
	elif corda:
		_chiudi("corda")
	elif cappuccio:
		_chiudi("cappuccio")
	else:
		_chiudi("botola")


func _chiudi(come: String) -> void:
	if finita != "":
		return
	finita = come
	corvo = -1.0
	finali_visti[come] = int(finali_visti.get(come, 0)) + 1
	eventi.append(["", str(dati["finali"][come]) if int(finali_visti[come]) == 1 else "BUIO."])


## il boia ha preso Kilgore (chi usa le regole decide quando: vicinanza, colpo)
func preso_dal_boia() -> void:
	_chiudi("boia")


## chi vede il banco vuoto lo impara
func visto_banco() -> void:
	if giudice() == "pozzo":
		impara("giudice")


# ------------------------------------------------------------------ cosa si puo' fare in un luogo: [[id, testo]]
func azioni(luogo: String) -> Array:
	if finita != "":
		return []
	var a: Array = []
	match luogo:
		"patibolo":
			if t >= ora("boia_torna") and not corda and not gabbia:
				a.append(["corda", "TAGLIA LA CORDA"])
		"torre":
			if boia() != "torre" and not orologio:
				a.append(["torre", "SALI COL RAMPINO" + (" E RIPARA L'OROLOGIO" if lancetta and chiave else "")])
		"banco":
			if giudice() == "banco":
				a.append(["giudice", "PARLA COL GIUDICE"])
			elif not lancetta:
				if sa.has("simboli") and not inceppato:
					a.append(["cassetto", "APRI IL CASSETTO: " + " ".join(combinazione)])
				else:
					a.append(["cassetto", "PROVA IL CASSETTO"])
		"gabbia":
			if orologiaio() == "gabbia":
				a.append(["orologiaio", "PARLA CON L'OROLOGIAIO"])
				if notte > 1:
					a.append(["tre_secondi", "CHIEDIGLI DEI TRE SECONDI (LA CARTELLA DEL SANATORIO)"])
					a.append(["gabbia", "APRI LA GABBIA"])
		"quercia":
			if boscaiolo == "vivo":
				a.append(["boscaiolo", "PARLA COL BOSCAIOLO"])
				if sa.has("lettera"):
					a.append(["agnese", "«CARA AGNESE, HO PAURA DEI TEMPORALI»"])
			elif boscaiolo == "morto":
				a.append(["corpo", "FRUGA SOTTO LA QUERCIA"])
		"lupi":
			if boia() == "lupi":
				a.append(["cappuccio", "COLPISCI IL BOIA ALLE SPALLE"])
		"panchina":
			a.append(["panchina", "SIEDITI FINO AL PROSSIMO RINTOCCO"])
		"bosco":
			a.append(["bosco", "SCAPPA NEL BOSCO"])
	return a


func puo(id: String, luogo: String) -> bool:
	return azioni(luogo).any(func(x): return x[0] == id)


## fa un'azione. true = comincia il lavoro sull'orologio (poi si chiama lavora)
func fai(id: String, luogo: String) -> bool:
	if not puo(id, luogo):
		return false
	match id:
		"corda":
			corda = true
			_di("corda_tagliata")
		"torre":
			impara("orologio")
			if lancetta and chiave:
				return true
			_di("torre_manca_tutto" if not lancetta and not chiave else ("torre_manca_lancetta" if chiave else "torre_manca_chiave"))
		"giudice":
			_di("giudice")
		"cassetto":
			visto_banco()
			if inceppato:
				_di("cassetto_inceppato")
			elif sa.has("simboli"):
				lancetta = true
				_di("lancetta")
			else:
				inceppato = true
				_di("cassetto_ignoto")
		"orologiaio":
			if notte == 1:
				_di("orologiaio_prima")
			else:
				impara("orologio")
				_di("orologiaio")
		"tre_secondi":
			impara("simboli")
			_di("tre_secondi", " ".join(combinazione))
		"gabbia":
			gabbia = true
			_di("gabbia_aperta")
		"boscaiolo":
			impara("chiave")
			_di("boscaiolo")
		"agnese":
			boscaiolo = "salvo"
			chiave = true
			impara("chiave")
			_di("lettera_detta")
		"corpo":
			if notte == 1:
				_di("quercia_brucia")
			else:
				impara("lettera")
				impara("chiave")
				_di("lettera")
		"cappuccio":
			cappuccio = true
			_di("boia_colpito")
		"panchina":
			_siediti()
		"bosco":
			_chiudi("bosco")
	return false


func _siediti() -> void:
	for k in ["giudice_via", "giudice_torna", "fulmine", "lupi", "boia_torna", "mezzanotte"]:
		if t < ora(k) - 0.01:
			passa(ora(k) - t)
			return


# ------------------------------------------------------------------ l'orologio: si lavora tenendo premuto, coi corvi
## true finche' si puo' lavorare
func lavora(dt: float) -> bool:
	if finita != "" or orologio or not (lancetta and chiave):
		return false
	if boia() == "torre":
		preso_dal_boia()
		return false
	if corvo >= 0.0:
		corvo -= dt
		if corvo < 0.0:
			lavoro = maxf(0.0, lavoro - float(dati["orologio"]["corvo_danno"]))
			_corvo_fra = float(dati["orologio"]["corvo_ogni"])
	else:
		_corvo_fra -= dt
		if _corvo_fra <= 0.0:
			corvo = float(dati["orologio"]["corvo_tempo"])
	lavoro += dt
	if lavoro >= float(dati["orologio"]["secondi_lavoro"]):
		orologio = true
		corvo = -1.0
		_di("orologio_fatto")
		return false
	return true


func scaccia() -> bool:
	if corvo < 0.0:
		return false
	corvo = -1.0
	_corvo_fra = float(dati["orologio"]["corvo_ogni"])
	return true
