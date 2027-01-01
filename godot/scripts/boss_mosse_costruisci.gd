extends SceneTree
## Le mosse dei boss con la figura snodata (Carceriere, Falciatore, Impiccato, Madre delle melme, Gigante di ghiaccio,
## Gargoyle, Colosso di brace, Vampiro): una per ogni attacco di Enemy.BOSS_MOVES, piu' la firma, l'attesa e il passo.
## Ognuna finisce in scenes/personaggi/mosse_boss/<figura>.tres (inq_<figura>.tres per la versione inquieta): librerie
## di animazioni che si aprono e si cambiano nell'editor; il gioco le aggiunge alla figura col nome "boss" (w3d_skin.gd).
## In ogni attacco il colpo cade al tempo IMPATTO: il gioco regola la velocita' perche' coincida con l'attacco vero.
## Uso: godot --headless --path godot --script res://scripts/boss_mosse_costruisci.gd -- [figura ...] [--forza]
## --aggiungi rifa' solo "furia" e "morte" (chi le ha: ULTIME) e lascia le altre mosse come sono, ritocchi dell'editor compresi.
##
## Le pose sono in gradi: C corpo, T testa, D/S braccio destro/sinistro (x negativo = avanti e su, y = di lato),
## Da/Sa avambraccio, A arma, M mantello, Ad/As ali, K coda, O occhi; P spostamento del corpo, Q scala del corpo.

const DOVE := "res://scenes/personaggi/mosse_boss/"
const IMPATTO := 0.6
const SIM := 1.0 / 60.0
const ANTICIPO := 0.06      # la massa delle membra arriva tardi: si parte prima, cosi' il colpo cade su IMPATTO
const VIE := {"C": "Corpo", "T": "Corpo/Testa", "D": "Corpo/Braccio_dx", "S": "Corpo/Braccio_sx", "Da": "Corpo/Braccio_dx/Avambraccio_dx",
	"Sa": "Corpo/Braccio_sx/Avambraccio_sx", "A": "Corpo/Braccio_dx/Avambraccio_dx/Arma", "M": "Corpo/Mantello", "Ad": "Corpo/Ala_dx",
	"As": "Corpo/Ala_sx", "K": "Corpo/Coda", "O": "Corpo/Occhi"}
## la massa di ogni parte: [rapidita' (rad/s), smorzamento, ritardo (s)]. Il corpo guida, il resto lo segue
const MASSA := {"C": [30.0, 1.0, 0.0], "T": [17.0, 0.7, 0.03], "D": [30.0, 0.85, 0.0], "S": [24.0, 0.8, 0.03], "Da": [24.0, 0.6, 0.03], "Sa": [20.0, 0.6, 0.05],
	"A": [20.0, 0.5, 0.03], "M": [8.0, 0.45, 0.06], "Ad": [15.0, 0.6, 0.02], "As": [15.0, 0.6, 0.04], "K": [8.0, 0.45, 0.08], "O": [12.0, 0.6, 0.04]}
## figura -> peso (piu' e' alto piu' e' lento e affonda), ampiezza, passo [lunghezza, durata], firma
const BOSS := {
	"carceriere": {"peso": 1.25, "amp": 1.0, "passo": [0.4, 1.0], "firma": "carica"},
	"falciatore": {"peso": 0.8, "amp": 1.0, "passo": [0.0, 1.8], "firma": "svanisce"},
	"impiccato": {"peso": 0.8, "amp": 1.15, "passo": [0.38, 1.0], "firma": "corvi"},
	"madre_melme": {"peso": 1.3, "amp": 1.0, "passo": [0.0, 1.2], "firma": "partorisce"},
	"gigante_ghiaccio": {"peso": 1.5, "amp": 0.95, "passo": [0.44, 1.15], "firma": "schianto"},
	"gargoyle_colosso": {"peso": 1.4, "amp": 1.0, "passo": [0.4, 1.1], "firma": "picchiata"},
	"colosso_brace": {"peso": 1.5, "amp": 1.0, "passo": [0.42, 1.15], "firma": "solco"},
	"vampiro": {"peso": 0.8, "amp": 0.95, "passo": [0.4, 0.9], "firma": "mantello"},
	"signore": {"peso": 1.0, "amp": 0.72, "passo": [0.0, 1.7], "firma": "mantello"},
}

## chi ha gia' la furia (cambio di fase, enemy.gd FURIA) e la morte (w3d_skin.gd _cade_boss)
const ULTIME := ["carceriere"]

var nodi := {}          # canale -> Node3D
var fig: Node3D
var st := {}            # il boss che si sta facendo
var nome := ""
var vie := {}
var mani := {}          # D/S -> punti della mano nel suo ultimo giunto; A -> punti dell'arma
var presa := {}         # dx/sx -> com'e' fatta la presa (fabbrica_inquieta._presa); vuoto nella versione normale
var due := 0.0          # quanto la sinistra tiene l'arma (0..1)
var _due_media := 0.0
## l'arma pesante si tiene a due mani: dove va la sinistra lungo il manico, dal pugno destro (verso la punta = positivo)
const SECONDA := {"falciatore": -0.3, "gigante_ghiaccio": 0.17, "colosso_brace": -0.135}
const POLSO_MIN := 0.96      # fra manico e avambraccio: un polso vero non va oltre
const POLSO_MAX := 2.45
var gambe := {}         # lato -> [anca, ginocchio, caviglia, punti a riposo]
var _peggio := [0.0, ""]
var _sotto := 0.0
var _ora := 0.0
var _quale := ""


func _initialize() -> void:
	var arg := OS.get_cmdline_user_args()
	var quali := []
	for a in arg:
		if not a.begins_with("--"):
			quali.append(a)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DOVE))
	for b: String in BOSS:
		if not quali.is_empty() and not b in quali:
			continue
		for pre: String in ["", "inq_"]:
			var scena := "res://scenes/personaggi/%s%s.tscn" % ["inquieti/" if pre != "" else "", b]
			if not ResourceLoader.exists(scena):
				continue
			var fuori: String = DOVE + str(pre) + b + ".tres"
			if FileAccess.file_exists(fuori) and arg.has("--aggiungi"):
				if b in ULTIME:
					_carica(scena, b)
					var c_e: AnimationLibrary = load(fuori)
					for m in ["furia", "morte"]:
						_quale = m
						if c_e.has_animation(m):
							c_e.remove_animation(m)
						c_e.add_animation(m, _mossa(m))
					print("BOSS: ", fuori, " + furia e morte, err=", ResourceSaver.save(c_e, fuori), "  sotto terra ", snappedf(_sotto, 0.001))
					_sotto = 0.0
					_peggio = [0.0, ""]
					fig.free()
				continue
			if FileAccess.file_exists(fuori) and not arg.has("--forza"):
				print("BOSS: ", fuori, " esiste gia' (-- --forza per rifarla)")
				continue
			_carica(scena, b)
			var lib := AnimationLibrary.new()
			for m in ["fermo", "cammina", "anello", "ventaglio", "scatto", "pioggia", "richiamo", "doppio_ventaglio", "firma"]:
				_quale = m
				lib.add_animation(m, _mossa(m))
			for m in (["furia", "morte"] if b in ULTIME else []):
				_quale = m
				lib.add_animation(m, _mossa(m))
			var err := ResourceSaver.save(lib, fuori)
			print("BOSS: ", fuori, " err=", err, "  piede a terra fuori posto max ", snappedf(_peggio[0], 0.001), " ", _peggio[1], "  sotto terra ", snappedf(_sotto, 0.001))
			_sotto = 0.0
			_peggio = [0.0, ""]
			fig.free()
	quit()


func _carica(scena: String, b: String) -> void:
	nome = b
	st = BOSS[b]
	fig = (load(scena) as PackedScene).instantiate()
	nodi.clear()
	gambe.clear()
	for k: String in VIE:
		var n := fig.get_node_or_null("Verso/" + VIE[k])
		if n is Node3D:
			nodi[k] = n
	vie = VIE.duplicate()
	if not nodi.has("A") and fig.get_node_or_null("Verso/Corpo/Braccio_dx/Arma") is Node3D:      # la versione normale non ha il gomito
		vie["A"] = "Corpo/Braccio_dx/Arma"
		nodi["A"] = fig.get_node("Verso/Corpo/Braccio_dx/Arma")
	presa.clear()
	for l in ["dx", "sx"]:
		var av := fig.get_node_or_null("Verso/Corpo/Braccio_%s/Avambraccio_%s" % [l, l])
		if av != null and av.has_meta("presa"):
			presa[l] = av.get_meta("presa")
	_punti()
	for l in ["sx", "dx"]:
		var a := fig.get_node_or_null("Verso/Gamba_" + l) as Node3D
		var g := fig.get_node_or_null("Verso/Gamba_%s/Stinco_%s" % [l, l]) as Node3D
		var c := fig.get_node_or_null("Verso/Gamba_%s/Stinco_%s/Piede_%s" % [l, l, l]) as Node3D
		if a != null and g != null and c != null:
			gambe[l] = [a.position, g.position, c.position]


# ------------------------------------------------------------------ pose
## braccio sinistro specchiato: y e z cambiano segno
func _sp(v: Vector3) -> Vector3:
	return Vector3(v.x, -v.y, -v.z)


## le due braccia uguali e specchiate
func _due(p: Dictionary, br: Vector3, av: Vector3, storto := 6.0) -> Dictionary:
	p["D"] = br
	p["Da"] = av
	p["S"] = _sp(br) + Vector3(storto, 0, 0)
	p["Sa"] = _sp(av) - Vector3(storto, 0, 0)
	return p


func _mossa(m: String) -> Animation:
	var w: float = st["peso"]
	var giu := -0.055 * w      # quanto affonda sulle gambe
	var r := {}
	if nome == "madre_melme":
		return _melma(m)
	match m:
		"fermo":
			return _fermo()
		"cammina":
			return _cammina()
		"anello":      # si chiude su se' stesso e scoppia: tutto si apre in fuori
			var chiuso := _due({"W": Vector3(0.3, 0.8, 0.5), "P": Vector3(0, giu, -0.02), "C": Vector3(24, 4, 0), "T": Vector3(22, -6, 0), "M": Vector3(-8, 0, 0), "Ad": Vector3(0, -30, 0), "As": Vector3(0, 30, 0), "K": Vector3(14, 0, 0)}, Vector3(-48, -34, 0), Vector3(-78, 0, 0))
			var stretto := _con(chiuso, {"P": Vector3(0, giu * 0.45, 0), "C": Vector3(6, 2, 0), "T": Vector3(6, 0, 0)})
			var aperto := _due({"W": Vector3(0.75, 0.65, -0.1), "P": Vector3(0, giu * 0.25, 0.015), "C": Vector3(-15, -3, 0), "T": Vector3(-24, 5, 4), "M": Vector3(22, 0, 0), "Ad": Vector3(0, 34, 0), "As": Vector3(0, -34, 0), "K": Vector3(-20, 0, 0)}, Vector3(-42, 58, 62), Vector3(-14, 0, 0), -12.0)
			return _cuoci([[0.0, r], [0.24, chiuso], [0.47, stretto], [IMPATTO, aperto, "urto"], [0.95, _con(aperto, {"C": Vector3(4, 0, 0), "D": Vector3(8, -6, -14), "S": Vector3(10, 6, 12)})], [1.7, r]], 1.7)
		"ventaglio":
			return _fendente()
		"doppio_ventaglio":
			return _doppio()
		"scatto":      # si raccoglie sulla gamba dietro e parte; il gioco lo sposta per 0,3 s: le gambe si allungano
			var racc := {"W": Vector3(0.2, 0.8, 0.55), "P": Vector3(0, giu * 1.4, -0.07), "C": Vector3(20, 26, 0), "T": Vector3(-14, -20, 0), "D": Vector3(48, 20, 14), "Da": Vector3(-58, 0, 0), "S": Vector3(-46, 10, 0), "Sa": Vector3(-60, 0, 0), "M": Vector3(-6, 0, 0), "Ad": Vector3(0, -24, 0), "As": Vector3(0, 24, 0), "K": Vector3(12, 14, 0)}
			var parte := {"W": Vector3(0.0, 0.05, 1), "P": Vector3(0, giu * 0.7, 0.05), "C": Vector3(30, -22, 0), "T": Vector3(-24, 16, 0), "D": Vector3(-98, -12, 8), "Da": Vector3(-8, 0, 0), "S": Vector3(52, 0, -16), "Sa": Vector3(-30, 0, 0), "M": Vector3(46, 0, 0), "Ad": Vector3(0, 22, 0), "As": Vector3(0, -22, 0), "K": Vector3(-26, -10, 0)}
			var frena := {"W": Vector3(-0.2, 0.1, 0.95), "P": Vector3(0, giu * 1.7, 0.03), "C": Vector3(24, -12, 3), "T": Vector3(4, 8, 0), "D": Vector3(-52, -26, 4), "Da": Vector3(-26, 0, 0), "S": Vector3(-14, 0, -30), "Sa": Vector3(-34, 0, 0), "M": Vector3(-14, 0, 0), "K": Vector3(12, 0, 0)}
			return _cuoci([[0.0, r], [0.4, racc], [0.55, _con(racc, {"P": Vector3(0, giu * 0.25, -0.01)})], [0.72, parte, "passa"], [0.98, frena, "urto"], [1.2, _con(frena, {"C": Vector3(5, 0, 0)})], [1.9, r]], 1.9, {
				"dx": [[0.12, 0.34, Vector3(0.02, 0, -0.13), 0.03], [0.6, 0.92, Vector3(0.0, 0, 0.17), 0.1], [1.4, 1.72, Vector3.ZERO, 0.05]],
				"sx": [[0.68, 1.02, Vector3(-0.02, 0, -0.1), 0.09], [1.62, 1.88, Vector3.ZERO, 0.04]]})
		"pioggia":      # chiama il colpo dal cielo: su con tutto il corpo, poi lo strappa giu'
			var alto := _due({"W": Vector3(0.1, 0.9, -0.45), "P": Vector3(0, giu * 0.15, -0.02), "C": Vector3(-14, 0, 0), "T": Vector3(-30, 0, 5), "M": Vector3(10, 0, 0), "Ad": Vector3(0, 26, 0), "As": Vector3(0, -26, 0), "K": Vector3(-10, 0, 0)}, Vector3(-158, 12, 14), Vector3(-16, 0, 0), 14.0)
			var strappa := _due({"W": Vector3(0.05, 0.05, 1), "P": Vector3(0, giu * 1.6, 0.03), "C": Vector3(27, 0, 0), "T": Vector3(-10, 0, -3), "M": Vector3(-16, 0, 0), "Ad": Vector3(0, -20, 0), "As": Vector3(0, 20, 0), "K": Vector3(16, 0, 0)}, Vector3(-40, 14, 10), Vector3(-34, 0, 0), 8.0)
			return _cuoci([[0.0, r], [0.14, _con(strappa, {"W": Vector3(0, 1, 0.15)}, 0.45)], [0.36, alto], [0.46, _con(alto, {"C": Vector3(-3, 0, 0), "D": Vector3(-5, 0, 0), "S": Vector3(-4, 0, 0)})], [IMPATTO, strappa, "urto"], [0.8, _con(strappa, {"P": Vector3(0, giu * 0.4, 0), "C": Vector3(5, 0, 0)})], [1.15, _con(strappa, {"T": Vector3(-6, 10, 0)}, 0.85)], [1.9, r]], 1.9)
		"richiamo":      # una mano verso terra, piano la solleva: i morti si alzano con lei
			var pianta := {"W": Vector3(0.4, 0.8, 0.3), "P": Vector3(0.0, giu * 2.0, 0.03), "C": Vector3(34, -14, -6), "T": Vector3(-18, 8, 0), "S": Vector3(-36, 4, -8), "Sa": Vector3(-4, 0, 0), "D": Vector3(34, 10, 26), "Da": Vector3(-24, 0, 0), "M": Vector3(-12, 0, 0), "Ad": Vector3(0, 16, 0), "As": Vector3(0, -16, 0), "K": Vector3(-8, 0, 0)}
			var solleva := {"W": Vector3(0.35, 0.9, 0.1), "P": Vector3(0, giu * 0.4, -0.02), "C": Vector3(-10, 12, 4), "T": Vector3(-20, -10, 6), "S": Vector3(-118, -8, -20), "Sa": Vector3(-46, 0, 0), "D": Vector3(-24, 26, 30), "Da": Vector3(-30, 0, 0), "M": Vector3(8, 0, 0), "Ad": Vector3(0, 26, 0), "As": Vector3(0, -26, 0), "K": Vector3(-12, 0, 0)}
			return _cuoci([[0.0, r], [0.36, pianta], [0.48, _con(pianta, {"P": Vector3(0, giu * 0.2, 0)})], [0.9, solleva], [1.35, _con(solleva, {"S": Vector3(-6, 0, 4), "Sa": Vector3(-12, 0, 0), "T": Vector3(-4, 4, 0)})], [2.1, r]], 2.1, {
				"sx": [[0.06, 0.3, Vector3(-0.01, 0, 0.12), 0.05], [1.5, 1.85, Vector3.ZERO, 0.05]]})
		"firma":
			return _firma()
		"furia":
			return _furia()
		"morte":
			return _morte()
	return null


## cambia fase: incassa, si raccoglie, si apre in un urlo verso l'alto e pianta tutto a terra a FURIA_COLPO, quando parte l'onda d'urto
const FURIA_COLPO := 0.95
func _furia() -> Animation:
	var giu := -0.055 * float(st["peso"])
	var incassa := {"W": Vector3(0.3, 0.8, 0.4), "P": Vector3(0.0, giu * 1.7, -0.03), "C": Vector3(34, 10, -5), "T": Vector3(26, -8, 6), "D": Vector3(-20, -14, 10), "Da": Vector3(-50, 0, 0), "S": Vector3(-34, 16, -6), "Sa": Vector3(-66, 0, 0)}
	var urla := _due({"W": Vector3(0.75, 0.75, -0.2), "P": Vector3(0, giu * 0.2, -0.03), "C": Vector3(-22, -4, 0), "T": Vector3(-34, 5, 3)}, Vector3(-34, 40, 70), Vector3(-34, 0, 0), -10.0)
	var leva := _due({"W": Vector3(0.1, 0.8, -0.6), "P": Vector3(0, giu * 0.1, -0.03), "C": Vector3(-18, 6, 0), "T": Vector3(-16, -4, 0)}, Vector3(-150, 4, 14), Vector3(-26, 0, 0), 10.0)
	var pianta := _due({"W": Vector3(0.05, -0.1, 1), "P": Vector3(0, giu * 2.2, 0.05), "C": Vector3(42, -4, 0), "T": Vector3(-30, 4, 0)}, Vector3(-66, 6, 10), Vector3(-10, 0, 0), 4.0)
	return _cuoci([[0.0, {}], [0.17, incassa], [0.42, urla], [0.52, _con(urla, {"C": Vector3(-3, 5, 2), "T": Vector3(-3, -9, -4)})], [0.62, _con(urla, {"C": Vector3(-2, -5, -2), "T": Vector3(-2, 9, 4)})],
		[0.8, leva], [FURIA_COLPO, pianta, "urto"], [1.13, _con(pianta, {"P": Vector3(0, giu * 0.3, 0), "C": Vector3(5, 0, 0)})], [1.4, _con(pianta, {"T": Vector3(-4, 0, 0)}, 0.85)], [1.9, {}]], 1.9, {
		"sx": [[0.72, 0.94, Vector3(-0.02, 0, 0.13), 0.08], [1.5, 1.8, Vector3.ZERO, 0.04]]})


## la morte: il colpo lo rovescia indietro, un passo per reggersi, le ginocchia cedono sotto l'armatura; resta un momento in
## ginocchio, alza la testa, poi il peso se lo porta giu' in avanti. Non torna in guardia: l'ultima posa resta a terra
func _morte() -> Animation:
	var colpito := {"W": Vector3(0.6, 0.75, 0.1), "P": Vector3(0, -0.03, -0.06), "C": Vector3(-20, -16, 6), "T": Vector3(-26, 12, -8), "D": Vector3(-30, 30, 40), "Da": Vector3(-20, 0, 0), "S": Vector3(-44, -20, -46), "Sa": Vector3(-20, 0, 0)}
	var barcolla := {"W": Vector3(0.45, 0.1, 0.85), "P": Vector3(0.02, -0.1, -0.05), "C": Vector3(26, 12, -8), "T": Vector3(24, -6, 8), "D": Vector3(-14, 6, 14), "Da": Vector3(-8, 0, 0), "S": Vector3(-46, 30, 0), "Sa": Vector3(-74, 0, 0)}
	var ginocchia := {"W": Vector3(0.5, -0.12, 0.85), "P": Vector3(0.0, -0.265, 0.01), "C": Vector3(24, 6, 4), "T": Vector3(32, 0, -4), "D": Vector3(-18, 8, 16), "Da": Vector3(-6, 0, 0), "S": Vector3(-8, 0, -14), "Sa": Vector3(-10, 0, 0)}
	var guarda := _con(ginocchia, {"C": Vector3(-20, -4, -2), "T": Vector3(-52, 6, 8), "D": Vector3(8, 0, 0), "S": Vector3(8, 0, -4)})
	var cede := _con(ginocchia, {"C": Vector3(6, 0, 4), "T": Vector3(14, 0, 10), "S": Vector3(-44, 0, -8), "D": Vector3(-20, 0, 4)})
	var steso := {"W": Vector3(0.6, 0.0, 0.8), "P": Vector3(0.02, -0.4, 0.23), "C": Vector3(84, 0, 7), "T": Vector3(-14, 46, 0), "D": Vector3(-118, 0, 34), "Da": Vector3(-16, 0, 0), "S": Vector3(-176, 0, -26), "Sa": Vector3(-2, 0, 0)}
	var dietro := Vector3(0, 0, -0.27)
	return _cuoci([[0.0, {}], [0.16, colpito, "urto"], [0.36, _con(colpito, {"C": Vector3(3, 4, 0)})], [0.72, barcolla], [0.95, _con(barcolla, {"C": Vector3(6, -4, 4), "P": Vector3(-0.01, -0.03, 0)})],
		[1.22, ginocchia, "urto"], [1.36, _con(ginocchia, {"C": Vector3(9, 0, 0), "T": Vector3(8, 0, 0)})], [1.95, guarda], [2.35, _con(guarda, {"T": Vector3(4, -3, 0)})], [2.62, cede],
		[3.02, steso, "urto"], [3.14, _con(steso, {"P": Vector3(0, 0.018, 0), "C": Vector3(-3, 0, 0)})], [3.28, steso], [3.8, _con(steso, {"T": Vector3(4, 5, 0)})]], 3.8, {"resta": true,
		"dx": [[0.12, 0.36, Vector3(0.02, 0, -0.16), 0.06], [0.98, 1.2, Vector3(0.03, 0, -0.27), 0.0, 1.25]],
		"sx": [[0.5, 0.74, Vector3(-0.02, 0, 0.03), 0.04], [1.04, 1.3, dietro, 0.0, 1.25]]})


func _con(p: Dictionary, piu: Dictionary, k := 1.0) -> Dictionary:
	var q := {}
	for c in p:
		q[c] = (p[c] as Vector3) * (1.0 if c == "W" else k) if c != "Q" else Vector3.ONE.lerp(p[c], k)
	for c in piu:
		if c == "W":
			q[c] = piu[c]
			continue
		q[c] = (q.get(c, Vector3.ZERO) as Vector3) + piu[c]
	return q


## il fendente largo: si avvita sulle anche, il braccio parte per ultimo e passa davanti basso, il corpo lo segue
func _fendente() -> Animation:
	var giu := -0.055 * float(st["peso"])
	var carica := {"W": Vector3(0.7, 0.4, -0.6), "P": Vector3(0.015, giu, -0.03), "C": Vector3(4, 38, -5), "T": Vector3(0, -30, 0), "D": Vector3(-78, 74, 0), "Da": Vector3(-38, 0, 0), "S": Vector3(-34, -10, 0), "Sa": Vector3(-56, 0, 0), "M": Vector3(4, 12, 0), "Ad": Vector3(0, -18, 0), "As": Vector3(0, -24, 0), "K": Vector3(0, -22, 0)}
	var taglia := {"W": Vector3(0.15, 0.05, 1), "P": Vector3(-0.005, giu * 1.3, 0.04), "C": Vector3(15, -14, 4), "T": Vector3(-4, 10, 0), "D": Vector3(-74, -6, 0), "Da": Vector3(-6, 0, 0), "S": Vector3(18, 0, -30), "Sa": Vector3(-24, 0, 0), "M": Vector3(10, -10, 0), "Ad": Vector3(0, 14, 0), "As": Vector3(0, -8, 0), "K": Vector3(0, 14, 0)}
	var oltre := {"W": Vector3(-0.8, 0.15, 0.55), "P": Vector3(-0.02, giu * 1.35, 0.045), "C": Vector3(17, -46, 6), "T": Vector3(0, 32, 0), "D": Vector3(-58, -62, 0), "Da": Vector3(-34, 0, 0), "S": Vector3(34, 0, -38), "Sa": Vector3(-20, 0, 0), "M": Vector3(4, -24, 0), "Ad": Vector3(0, 24, 0), "As": Vector3(0, 10, 0), "K": Vector3(0, 28, 0)}
	return _cuoci([[0.0, {}], [0.32, carica], [0.46, _con(carica, {"C": Vector3(0, 5, 0), "D": Vector3(0, 8, 0)})], [IMPATTO, taglia, "passa"], [0.76, oltre], [1.05, _con(oltre, {"C": Vector3(0, 6, 0), "D": Vector3(6, 6, 0)})], [1.75, {}]], 1.75, {
		"sx": [[0.34, 0.58, Vector3(-0.01, 0, 0.14), 0.05], [1.25, 1.6, Vector3.ZERO, 0.04]]})


## due fendenti: il secondo torna indietro sfruttando la rotazione del primo
func _doppio() -> Animation:
	var giu := -0.055 * float(st["peso"])
	var c1 := {"W": Vector3(0.7, 0.4, -0.6), "P": Vector3(0.015, giu, -0.03), "C": Vector3(2, 40, -6), "T": Vector3(0, -32, 0), "D": Vector3(-84, 80, 0), "Da": Vector3(-34, 0, 0), "S": Vector3(-70, 18, 0), "Sa": Vector3(-40, 0, 0), "M": Vector3(4, 14, 0), "K": Vector3(0, -22, 0), "Ad": Vector3(0, -18, 0)}
	var t1 := {"W": Vector3(0.15, 0.05, 1), "P": Vector3(0, giu * 1.3, 0.04), "C": Vector3(14, -10, 4), "T": Vector3(-4, 8, 0), "D": Vector3(-74, -4, 0), "Da": Vector3(-6, 0, 0), "S": Vector3(-40, -60, 0), "Sa": Vector3(-20, 0, 0), "M": Vector3(8, -10, 0), "K": Vector3(0, 12, 0)}
	var o1 := {"W": Vector3(-0.75, 0.3, 0.55), "P": Vector3(-0.02, giu * 1.2, 0.03), "C": Vector3(12, -46, 6), "T": Vector3(0, 34, 0), "D": Vector3(-72, -58, 0), "Da": Vector3(-46, 0, 0), "S": Vector3(-82, -74, 0), "Sa": Vector3(-24, 0, 0), "M": Vector3(4, -24, 0), "K": Vector3(0, 28, 0), "As": Vector3(0, 22, 0)}
	var t2 := {"W": Vector3(-0.1, 0.05, 1), "P": Vector3(0.01, giu * 1.5, 0.05), "C": Vector3(18, 14, -4), "T": Vector3(-6, -8, 0), "D": Vector3(-66, 34, 10), "Da": Vector3(-8, 0, 0), "S": Vector3(-74, 10, 0), "Sa": Vector3(-8, 0, 0), "M": Vector3(8, 12, 0), "K": Vector3(0, -14, 0)}
	var o2 := {"W": Vector3(0.85, 0.2, 0.45), "P": Vector3(0.02, giu * 1.4, 0.04), "C": Vector3(16, 40, -6), "T": Vector3(0, -26, 0), "D": Vector3(-30, 66, 26), "Da": Vector3(-24, 0, 0), "S": Vector3(-60, 46, 0), "Sa": Vector3(-36, 0, 0), "M": Vector3(2, 24, 0), "K": Vector3(0, -26, 0)}
	return _cuoci([[0.0, {}], [0.34, c1], [0.47, _con(c1, {"C": Vector3(0, 4, 0)})], [IMPATTO, t1, "passa"], [0.75, o1], [0.84, _con(o1, {"C": Vector3(0, -3, 0)})], [1.0, t2, "passa"], [1.18, o2], [1.4, _con(o2, {"C": Vector3(0, -5, 0)})], [2.1, {}]], 2.1, {
		"sx": [[0.36, 0.58, Vector3(-0.01, 0, 0.13), 0.05], [1.68, 1.98, Vector3.ZERO, 0.04]],
		"dx": [[0.78, 0.98, Vector3(0.01, 0, 0.15), 0.05], [1.4, 1.72, Vector3.ZERO, 0.04]]})


## la mossa che ha solo lui
func _firma() -> Animation:
	var giu := -0.055 * float(st["peso"])
	match str(st["firma"]):
		"carica":      # tre cariche di fila: abbassa la spalla come un ariete, raschia col piede
			var spalla := {"W": Vector3(0.1, 0.9, 0.4), "P": Vector3(0, giu * 1.5, -0.05), "C": Vector3(36, 32, 6), "T": Vector3(-28, -26, 0), "D": Vector3(-30, -20, 0), "Da": Vector3(-86, 0, 0), "S": Vector3(-58, 26, 0), "Sa": Vector3(-88, 0, 0)}
			var urta := _con(spalla, {"P": Vector3(0, 0.02, 0.12), "C": Vector3(8, 14, 0), "T": Vector3(-6, -10, 0)})
			var frena := {"P": Vector3(0, giu * 1.8, 0.02), "C": Vector3(14, -10, -4), "T": Vector3(8, 6, 0), "D": Vector3(-24, 30, 44), "Da": Vector3(-26, 0, 0), "S": Vector3(-30, -24, -44), "Sa": Vector3(-24, 0, 0)}
			return _cuoci([[0.0, {}], [0.3, spalla], [0.52, _con(spalla, {"P": Vector3(0, giu * 0.3, -0.02), "C": Vector3(4, 4, 0)})], [0.7, urta, "passa"], [0.98, frena, "urto"], [1.2, _con(frena, {"C": Vector3(5, 0, 0)})], [1.95, {}]], 1.95, {
				"dx": [[0.1, 0.26, Vector3(0.0, 0, -0.16), 0.02], [0.28, 0.42, Vector3(0.0, 0, -0.06), 0.05], [0.42, 0.56, Vector3(0.0, 0, -0.17), 0.0], [0.62, 0.9, Vector3(0.01, 0, 0.15), 0.1], [1.4, 1.75, Vector3.ZERO, 0.05]],
				"sx": [[0.72, 1.0, Vector3(-0.02, 0, -0.08), 0.09], [1.65, 1.92, Vector3.ZERO, 0.04]]})
		"svanisce":      # si accartoccia nel mantello (il gioco lo sposta alle spalle di Kilgore) e riappare con la falce in alto
			var avvolto := _due({"W": Vector3(0.1, 0.95, 0.2), "P": Vector3(0, -0.22, 0), "C": Vector3(38, 0, 0), "T": Vector3(30, 0, 0), "M": Vector3(-10, 0, 0), "Q": Vector3(0.62, 0.8, 0.62)}, Vector3(-58, -46, 0), Vector3(-90, 0, 0))
			var sorge := {"W": Vector3(0.3, 0.65, -0.7), "P": Vector3(0, 0.12, -0.03), "C": Vector3(-14, 34, 0), "T": Vector3(12, -26, 0), "D": Vector3(-150, 40, 0), "Da": Vector3(-30, 0, 0), "S": Vector3(-130, 20, 0), "Sa": Vector3(-40, 0, 0), "M": Vector3(-8, 10, 0)}
			var miete := {"W": Vector3(-0.6, -0.05, 0.8), "P": Vector3(0, -0.12, 0.1), "C": Vector3(32, -40, 6), "T": Vector3(-14, 30, 0), "D": Vector3(-50, -52, 0), "Da": Vector3(-10, 0, 0), "S": Vector3(-30, -30, 0), "Sa": Vector3(-20, 0, 0), "M": Vector3(34, -20, 0)}
			return _cuoci([[0.0, {}], [0.2, _con({}, {"P": Vector3(0, 0.05, 0), "C": Vector3(-8, 0, 0), "D": Vector3(-20, 30, 30), "S": Vector3(-20, -30, -30)})], [IMPATTO, avvolto, "urto"], [0.92, sorge], [1.08, _con(sorge, {"C": Vector3(-4, 4, 0)})], [1.28, miete, "urto"], [1.55, _con(miete, {"C": Vector3(4, -8, 0)})], [2.4, {}]], 2.4)
		"corvi":      # il corpo si tende come appeso alla corda, la testa cade di lato, le braccia si aprono: escono i corvi
			var pende := _due({"P": Vector3(0, giu * 0.6, 0.02), "C": Vector3(18, 0, 9), "T": Vector3(34, 0, 22), "M": Vector3.ZERO}, Vector3(-8, -6, 0), Vector3(-6, 0, 0), 4.0)
			var croce := _due({"P": Vector3(0, giu * 0.1, -0.02), "C": Vector3(-20, 0, -7), "T": Vector3(-34, 8, -26)}, Vector3(-30, 40, 84), Vector3(-20, 0, 0), -16.0)
			return _cuoci([[0.0, {}], [0.34, pende], [0.48, _con(pende, {"C": Vector3(3, 0, 3)})], [IMPATTO, croce, "urto"], [0.8, _con(croce, {"C": Vector3(5, 0, 9), "T": Vector3(8, 0, 20), "S": Vector3(0, 0, 10)})], [1.0, _con(croce, {"C": Vector3(0, 0, -4), "T": Vector3(4, 0, 4)})], [1.35, _con(croce, {"C": Vector3(6, 0, 5), "T": Vector3(14, 0, 14)}, 0.9)], [2.2, {}]], 2.2)
		"schianto":      # solleva il ghiaccio con tutte e due le braccia e lo abbatte; le ginocchia cedono sotto il peso
			var su := _due({"W": Vector3(0, 0.6, -0.8), "P": Vector3(0, giu * 0.1, -0.03), "C": Vector3(-22, 0, 0), "T": Vector3(-14, 0, 6)}, Vector3(-168, -8, 0), Vector3(-34, 0, 0), 8.0)
			var a_terra := _due({"W": Vector3(0, -0.1, 1), "P": Vector3(0, giu * 2.3, 0.05), "C": Vector3(43, 0, 0), "T": Vector3(-30, 0, 0)}, Vector3(-76, -8, 0), Vector3(-6, 0, 0), 4.0)
			return _cuoci([[0.0, {}], [0.12, _con(a_terra, {"W": Vector3(0, 1, 0.15)}, 0.35)], [0.38, su], [0.46, _con(su, {"C": Vector3(-3, 0, 0)})], [IMPATTO, a_terra, "urto"], [0.78, _con(a_terra, {"P": Vector3(0, giu * 0.5, 0), "C": Vector3(6, 0, 0), "T": Vector3(12, 0, 0)})], [1.3, _con(a_terra, {"T": Vector3(4, 8, 0), "C": Vector3(-4, 0, 3)})], [2.3, {}]], 2.3, {
				"sx": [[0.4, 0.59, Vector3(-0.03, 0, 0.1), 0.07], [1.75, 2.1, Vector3.ZERO, 0.05]]})
		"picchiata":      # balza con un colpo d'ali, resta sospeso, e un secondo dopo si schianta (l'avviso a terra dura un secondo)
			var racc := _due({"P": Vector3(0, giu * 2.2, -0.02), "C": Vector3(34, 0, 0), "T": Vector3(-20, 0, 0), "Ad": Vector3(0, 40, 20), "As": Vector3(0, -40, -20), "K": Vector3(-24, 0, 0)}, Vector3(30, 0, 24), Vector3(-30, 0, 0))
			var balza := _due({"P": Vector3(0, 0.55, 0.0), "C": Vector3(-8, 0, 0), "T": Vector3(10, 0, 0), "Ad": Vector3(0, -34, -46), "As": Vector3(0, 34, 46), "K": Vector3(26, 0, 0)}, Vector3(-20, 0, 50), Vector3(-40, 0, 0))
			var plana := _due({"P": Vector3(0, 0.95, 0.0), "C": Vector3(26, 0, 0), "T": Vector3(16, 0, 0), "Ad": Vector3(0, 30, 40), "As": Vector3(0, -30, -40), "K": Vector3(-10, 0, 0)}, Vector3(-60, 20, 40), Vector3(-50, 0, 0))
			var cade := _due({"P": Vector3(0, giu * 2.4, 0.03), "C": Vector3(48, 0, 0), "T": Vector3(-30, 0, 0), "Ad": Vector3(0, 46, 10), "As": Vector3(0, -46, -10), "K": Vector3(-30, 0, 0)}, Vector3(-58, 8, 14), Vector3(-6, 0, 0))
			return _cuoci([[0.0, {}], [0.36, racc], [0.48, _con(racc, {"P": Vector3(0, giu * 0.2, 0)})], [0.72, balza, "passa"], [0.95, plana], [1.2, _con(plana, {"P": Vector3(0, 0.03, 0), "Ad": Vector3(0, -40, -60), "As": Vector3(0, 40, 60)})], [IMPATTO + 1.0, cade, "urto"], [1.8, _con(cade, {"P": Vector3(0, giu * 0.4, 0), "C": Vector3(5, 0, 0), "T": Vector3(14, 0, 0)})], [2.1, _con(cade, {}, 0.95)], [2.9, {}]], 2.9, {
				"sx": [[0.56, 1.58, Vector3(-0.04, 0, 0.06), -1.0], [2.4, 2.7, Vector3.ZERO, 0.04]],
				"dx": [[0.56, 1.61, Vector3(0.04, 0, -0.05), -1.0], [2.55, 2.85, Vector3.ZERO, 0.04]]})
		"solco":      # la mazza sopra la testa con due mani, poi a terra davanti: da li' parte la fila di fiamme
			var su := {"W": Vector3(0.05, 0.6, -0.8), "P": Vector3(0.01, giu * 0.2, -0.04), "C": Vector3(-20, 18, 0), "T": Vector3(-6, -14, 0), "D": Vector3(-172, 4, 0), "Da": Vector3(-30, 0, 0), "S": Vector3(-150, 26, 0), "Sa": Vector3(-44, 0, 0)}
			var batte := {"W": Vector3(0, -0.1, 1), "P": Vector3(0, giu * 2.2, 0.07), "C": Vector3(41, -8, 0), "T": Vector3(-30, 6, 0), "D": Vector3(-72, -10, 0), "Da": Vector3(-4, 0, 0), "S": Vector3(-56, 24, 0), "Sa": Vector3(-10, 0, 0)}
			return _cuoci([[0.0, {}], [0.36, su], [0.46, _con(su, {"C": Vector3(-4, 2, 0)})], [IMPATTO, batte, "urto"], [0.8, _con(batte, {"P": Vector3(0, giu * 0.4, 0), "C": Vector3(6, 0, 0)})], [1.4, _con(batte, {"T": Vector3(-6, 0, 0), "C": Vector3(-3, 0, 0)})], [2.3, {}]], 2.3, {
				"dx": [[0.38, 0.6, Vector3(0.02, 0, 0.15), 0.07], [1.75, 2.1, Vector3.ZERO, 0.05]]})
		"mantello":      # si copre il volto col mantello, poi lo spalanca: escono i pipistrelli
			var coperto := {"P": Vector3(0, giu * 0.9, 0), "C": Vector3(16, 30, 0), "T": Vector3(20, 10, 0), "D": Vector3(-88, -50, 0), "Da": Vector3(-74, 0, 0), "S": Vector3(-40, 30, 0), "Sa": Vector3(-80, 0, 0), "M": Vector3(-12, 20, 0)}
			var spalanca := _due({"P": Vector3(0, giu * 0.1, 0.02), "C": Vector3(-17, -8, 0), "T": Vector3(-20, 6, 5), "M": Vector3(42, 0, 0)}, Vector3(-46, 62, 76), Vector3(-16, 0, 0), -10.0)
			return _cuoci([[0.0, {}], [0.3, coperto], [0.48, _con(coperto, {"C": Vector3(5, 4, 0), "T": Vector3(6, 0, 0)})], [IMPATTO, spalanca, "urto"], [1.05, _con(spalanca, {"C": Vector3(4, 0, 0), "D": Vector3(6, 0, -10), "S": Vector3(6, 0, 10)})], [1.9, {}]], 1.9)
	return null


## in guardia: due respiri diversi, il peso che passa da una gamba all'altra, la testa che cerca
func _fermo() -> Animation:
	var w: float = st["peso"]
	var giu := -0.02 * w
	var o := 0.05 if gambe.is_empty() else 0.0      # chi galleggia sale e scende di piu'
	var dentro := {"P": Vector3(0.012, giu * 0.4 + o, 0), "C": Vector3(-2.5, 2, 1), "T": Vector3(-3, 5, 1), "D": Vector3(-7, 2, 5), "Da": Vector3(-14, 0, 0), "S": Vector3(-5, -2, -5), "Sa": Vector3(-16, 0, 0), "M": Vector3(3, 0, 1), "Ad": Vector3(0, 6, 0), "As": Vector3(0, -6, 0), "K": Vector3(0, 9, 0), "riposo": Vector3.ZERO}
	var fuori := {"P": Vector3(0.018, giu * 1.4 - o, 0.005), "C": Vector3(5, 1, 1.5), "T": Vector3(3, 11, 2), "D": Vector3(-3, 0, 2), "Da": Vector3(-20, 0, 0), "S": Vector3(-8, 0, -2), "Sa": Vector3(-11, 0, 0), "M": Vector3(-2, 0, -1), "Ad": Vector3(0, -3, 0), "As": Vector3(0, 3, 0), "K": Vector3(0, -4, 0), "riposo": Vector3.ZERO}
	var dentro2 := {"P": Vector3(-0.012, giu * 0.5 + o, 0), "C": Vector3(-1.5, -3, -1), "T": Vector3(-4, -8, -2), "D": Vector3(-6, 0, 4), "Da": Vector3(-12, 0, 0), "S": Vector3(-4, 0, -6), "Sa": Vector3(-20, 0, 0), "M": Vector3(3, 0, -1), "Ad": Vector3(0, 5, 0), "As": Vector3(0, -7, 0), "K": Vector3(0, -10, 0), "riposo": Vector3.ZERO}
	var fuori2 := {"P": Vector3(-0.018, giu * 1.5 - o, 0.005), "C": Vector3(5.5, -2, -1.5), "T": Vector3(2, -12, -3), "D": Vector3(-2, 0, 3), "Da": Vector3(-17, 0, 0), "S": Vector3(-9, 0, -3), "Sa": Vector3(-13, 0, 0), "M": Vector3(-2, 0, 1), "Ad": Vector3(0, -2, 0), "As": Vector3(0, 4, 0), "K": Vector3(0, 5, 0), "riposo": Vector3.ZERO}
	var k := lerpf(0.9, 1.1, w - 0.8)
	return _cuoci([[0.0, fuori2], [1.15 * k, dentro], [2.4 * k, fuori], [3.3 * k, dentro2]], 4.7 * k, {}, true)


const APPOGGIO := 0.62


## il passo: il corpo cade sulla gamba che si posa e risale su quella che regge, le spalle girano contro il bacino
func _cammina() -> Animation:
	var w: float = st["peso"]
	var lungo: float = st["passo"][0]
	var ciclo: float = st["passo"][1]
	var chiavi := []
	var n := 24
	for i in n:
		var t := float(i) / n
		var f := TAU * t
		var cade := 0.5 + 0.5 * cos(2.0 * f - 0.9)      # massimo poco dopo ogni appoggio (t = 0 il sinistro, 0,5 il destro)
		var p := {"P": Vector3(-0.018 * w * sin(f + 0.5), -0.03 * w - 0.024 * w * cade, 0.0), "C": Vector3(7.0 + 2.5 * w * cade, 8.0 * cos(f), -3.2 * w * sin(f + 0.5)),
			"T": Vector3(-5.0 - 2.0 * cade, -7.0 * cos(f), 2.5 * sin(f)), "D": Vector3(-24.0 * cos(f) - 4.0, 0, 6), "Da": Vector3(-20.0 - 12.0 * cos(f), 0, 0),
			"S": Vector3(24.0 * cos(f) - 4.0, 0, -6), "Sa": Vector3(-20.0 + 12.0 * cos(f), 0, 0), "M": Vector3(13.0 + 4.0 * cade, 4.0 * sin(f), 0),
			"Ad": Vector3(0, 6.0 * cos(2.0 * f), 0), "As": Vector3(0, -6.0 * cos(2.0 * f), 0), "K": Vector3(-6, 14.0 * sin(f), 0)}
		if gambe.is_empty():      # scivola sospeso, piegato in avanti, la stoffa dietro
			p = {"P": Vector3(0.02 * sin(f), 0.05 * sin(2.0 * f), 0), "C": Vector3(17.0 + 2.0 * sin(2.0 * f), 3.0 * sin(f), 2.5 * sin(f)), "T": Vector3(-13, -3.0 * sin(f), 0),
				"D": Vector3(-14.0 + 4.0 * sin(f), 0, 8), "Da": Vector3(-26, 0, 0), "S": Vector3(-30.0 + 5.0 * sin(f + 1.5), 0, -10), "Sa": Vector3(-34, 0, 0), "M": Vector3(24.0 + 6.0 * sin(2.0 * f + 1.0), 5.0 * sin(f), 0)}
		if presa.has("dx"):      # il braccio che porta l'arma dondola poco: il peso lo tiene giu'
			p["D"] = Vector3(-6.0 * cos(f) - 5.0 + 1.5 * cade, 0, 5)
			p["Da"] = Vector3(-4.0 - 3.0 * cos(f - 0.6), 0, 0)
		p["riposo"] = Vector3.ZERO
		chiavi.append([t * ciclo, p])
	var an := _cuoci(chiavi, ciclo, {"ciclo": lungo}, true)
	an.set_meta("velocita", lungo / (APPOGGIO * ciclo))      # unita' della figura al secondo: il gioco regola il passo su quanto si sposta
	return an


## la Madre delle melme: una massa molle che non perde volume; si schiaccia prima, si allunga nel colpo, trema dopo
func _melma(m: String) -> Animation:
	var g := func(alto: float, piega := Vector3.ZERO, sposta := Vector3.ZERO) -> Dictionary:
		var l := 1.0 / sqrt(alto)
		return {"Q": Vector3(l, alto, l), "C": piega, "O": -piega * 0.7, "P": sposta}
	match m:
		"fermo":
			return _cuoci([[0.0, g.call(0.97, Vector3(1, 0, 2))], [0.9, g.call(1.045, Vector3(-1, 0, 1))], [1.7, g.call(0.96, Vector3(1, 0, -2))], [2.5, g.call(1.03, Vector3(-1, 0, -1))]], 3.3, {}, true)
		"cammina":      # si allunga in avanti, poi si tira dietro il resto
			var an := _cuoci([[0.0, g.call(0.86, Vector3(3, 0, 1), Vector3(0, 0, 0.0))], [0.45, g.call(1.1, Vector3(13, 0, 0), Vector3(0, 0, 0.05))], [0.8, g.call(0.92, Vector3(6, 0, -1), Vector3(0, 0, 0.02))]], 1.2, {}, true)
			an.set_meta("velocita", 0.55)
			return an
		"anello":
			return _cuoci([[0.0, {}], [0.4, g.call(1.32)], [0.48, g.call(1.35)], [IMPATTO, g.call(0.58), "urto"], [0.9, g.call(1.12)], [1.7, {}]], 1.7)
		"ventaglio":
			return _cuoci([[0.0, {}], [0.42, g.call(0.86, Vector3(-16, 34, -10))], [IMPATTO, g.call(0.95, Vector3(18, -8, 6)), "passa"], [0.76, g.call(1.0, Vector3(14, -40, 10))], [1.7, {}]], 1.7)
		"doppio_ventaglio":
			return _cuoci([[0.0, {}], [0.42, g.call(0.86, Vector3(-16, 36, -10))], [IMPATTO, g.call(0.95, Vector3(18, -8, 6)), "passa"], [0.78, g.call(0.94, Vector3(12, -42, 10))], [1.0, g.call(0.98, Vector3(18, 10, -6)), "passa"], [1.18, g.call(1.0, Vector3(12, 38, -8))], [2.1, {}]], 2.1)
		"scatto":
			return _cuoci([[0.0, {}], [0.5, g.call(0.68, Vector3(-14, 0, 0), Vector3(0, 0, -0.08))], [0.72, g.call(1.18, Vector3(36, 0, 0), Vector3(0, 0.05, 0.08)), "passa"], [0.98, g.call(0.7, Vector3(8, 0, 0), Vector3(0, 0, 0.04)), "urto"], [1.9, {}]], 1.9)
		"pioggia":
			return _cuoci([[0.0, {}], [0.25, g.call(0.74)], [0.46, g.call(1.4, Vector3(-6, 0, 0))], [IMPATTO, g.call(0.72, Vector3(8, 0, 0)), "urto"], [1.9, {}]], 1.9)
		"richiamo":
			return _cuoci([[0.0, {}], [0.3, g.call(0.8, Vector3(10, 0, -12))], [IMPATTO, g.call(1.2, Vector3(-8, 0, 12))], [0.95, g.call(0.86, Vector3(8, 0, -8))], [1.25, g.call(1.12, Vector3(-4, 0, 4))], [2.1, {}]], 2.1)
	# firma: si gonfia, si contrae di colpo e sputa fuori le figlie; resta piu' bassa finche' non si riprende
	return _cuoci([[0.0, {}], [0.2, g.call(0.88)], [0.42, {"Q": Vector3(1.22, 1.2, 1.22), "C": Vector3(-6, 0, 0)}], [0.5, {"Q": Vector3(1.26, 1.23, 1.26), "C": Vector3(-7, 0, 0)}], [IMPATTO, {"Q": Vector3(0.84, 0.8, 0.84), "C": Vector3(12, 0, 0)}, "urto"], [1.3, g.call(0.78, Vector3(5, 0, 5))], [2.3, {}]], 2.3)


# ------------------------------------------------------------------ dalle pose alle chiavi
## la curva per le chiavi [tempo, vettore, tipo]: velocita' continua; "urto" arriva in piena velocita' e si ferma,
## "passa" si attraversa senza rallentare
func _traccia(k: Array) -> Array:
	var mi := []
	var mo := []
	for i in k.size():
		var a := Vector3.ZERO
		var b := Vector3.ZERO
		if i > 0 and i < k.size() - 1:
			var h0: float = k[i][0] - k[i - 1][0]
			var h1: float = k[i + 1][0] - k[i][0]
			var d0: Vector3 = (k[i][1] - k[i - 1][1]) / h0
			var d1: Vector3 = (k[i + 1][1] - k[i][1]) / h1
			for c in 3:
				if k[i][2] == "urto":
					a[c] = d0[c] * 2.0
					b[c] = clampf(a[c] * 0.3, -absf(d1[c]) * 2.5, absf(d1[c]) * 2.5) if a[c] * d1[c] > 0.0 else 0.0
				elif d0[c] * d1[c] > 0.0:
					a[c] = (h0 + h1) * 3.0 / ((2.0 * h1 + h0) / d0[c] + (h1 + 2.0 * h0) / d1[c])
					if k[i][2] == "passa":
						a[c] = signf(d0[c]) * minf(maxf(absf(d0[c]), absf(d1[c])) * 1.4, 2.8 * minf(absf(d0[c]), absf(d1[c])))
					b[c] = a[c]
		mi.append(a)
		mo.append(b)
	return [k, mi, mo]


func _leggi(tr: Array, t: float) -> Vector3:
	var k: Array = tr[0]
	if t <= k[0][0]:
		return k[0][1]
	for i in k.size() - 1:
		if t <= k[i + 1][0]:
			var d: float = k[i + 1][0] - k[i][0]
			var u: float = (t - k[i][0]) / d
			var u2 := u * u
			var u3 := u2 * u
			return k[i][1] * (2.0 * u3 - 3.0 * u2 + 1.0) + tr[2][i] * d * (u3 - 2.0 * u2 + u) + k[i + 1][1] * (3.0 * u2 - 2.0 * u3) + tr[1][i + 1] * d * (u3 - u2)
	return k[-1][1]


func _rv(q: Quaternion) -> Vector3:
	q = q.normalized()
	if q.w < 0.0:
		q = -q
	var a := q.get_angle()
	return Vector3.ZERO if a < 1e-5 else q.get_axis().normalized() * a


func _qv(v: Vector3) -> Quaternion:
	var a := v.length()
	return Quaternion.IDENTITY if a < 1e-6 else Quaternion(v / a, a)


## dove sta il piede l al tempo t: [scarto dal riposo, inclinazione (rad), quanto regge]
func _piede(passi: Dictionary, l: String, t: float, durata: float) -> Array:
	if passi.has("ciclo"):
		var lungo: float = passi["ciclo"]
		var ph := fposmod(t / durata - (0.0 if l == "sx" else 0.5), 1.0)
		if ph < APPOGGIO:
			return [Vector3(0, 0, lungo * (0.5 - ph / APPOGGIO)), 0.0, 1.0]
		var u := (ph - APPOGGIO) / (1.0 - APPOGGIO)
		return [Vector3(0, 0.085 * pow(sin(PI * pow(u, 0.8)), 1.2), lungo * (-0.5 + smoothstep(0.0, 1.0, u))), 0.6 * sin(TAU * u) * (1.0 - u * 0.4), maxf(1.0 - smoothstep(0.0, 0.4, u), smoothstep(0.6, 1.0, u))]
	var dov := Vector3.ZERO
	var inclina := 0.0      # quinto numero di un passo: come resta il piede dopo (in ginocchio sta sulla punta)
	for s: Array in passi.get(l, []):
		if t <= s[0]:
			break
		if t < s[1]:
			var u: float = (t - s[0]) / (s[1] - s[0])
			if s.size() > 4:      # non si alza, scivola indietro col ginocchio che cede
				return [dov.lerp(s[2], smoothstep(0.0, 1.0, u)), lerpf(inclina, s[4], u), 1.0]
			var h: float = s[3]
			var peso := maxf(1.0 - smoothstep(0.0, 0.35, u), smoothstep(0.65, 1.0, u))
			if h < 0.0:      # in volo: il piede pende sotto il corpo (lo decide chi chiama)
				return [dov.lerp(s[2], smoothstep(0.0, 1.0, u)), 0.7 * sin(PI * u), -1.0 - u]
			return [dov.lerp(s[2], smoothstep(0.0, 1.0, u)) + Vector3(0, h * pow(sin(PI * pow(u, 0.8)), 1.2), 0), 0.5 * sin(TAU * u) * (1.0 - u * 0.4), peso]
		dov = s[2]
		inclina = float(s[4]) if s.size() > 4 else 0.0
	return [dov, inclina, 1.0]


## i punti che non devono finire sotto terra
func _punti() -> void:
	mani.clear()
	for l in [["D", "Da", "dx"], ["S", "Sa", "sx"]]:
		if nodi.has(l[0]):
			mani[l[0]] = _angoli(nodi[l[1]] if nodi.has(l[1]) else nodi[l[0]], "Arma")
	if nodi.has("A"):
		mani["A"] = _angoli(nodi["A"], "")


func _angoli(n: Node3D, tranne: String) -> PackedVector3Array:
	var fuori := PackedVector3Array()
	var pila: Array = [[n, Transform3D.IDENTITY]]
	while not pila.is_empty():
		var v: Array = pila.pop_back()
		if v[0] is MeshInstance3D and (v[0] as MeshInstance3D).mesh != null:
			var tutti := (v[0] as MeshInstance3D).mesh.get_faces()
			for i in range(0, tutti.size(), maxi(1, tutti.size() / 60)):
				fuori.append((v[1] as Transform3D) * tutti[i])
		for c in (v[0] as Node).get_children():
			if c is Node3D and (tranne == "" or c.name != tranne):
				pila.append([c, (v[1] as Transform3D) * (c as Node3D).transform])
	return fuori


func _basso(l: String, fo: Dictionary, pos: Vector3, sc: Vector3) -> float:
	var t := Transform3D(Basis(_qv(fo["C"])).scaled_local(sc), (nodi["C"] as Node3D).position + pos)
	var cat: Array = {"D": ["D", "Da"], "S": ["S", "Sa"], "A": ["D", "Da", "A"]}[l]
	for c in cat:
		if nodi.has(c):
			t = t * Transform3D(_polso(fo[c]) if c == "A" else Basis(_qv(fo[c])), (nodi[c] as Node3D).position)
	var y := 1e9
	for p in mani[l]:
		y = minf(y, (t * p).y)
	return y


## mani e armi si fermano sul terreno: il braccio si alza (o il polso cede) quanto basta
func _sopra_terra(fo: Dictionary, pos: Vector3, sc: Vector3) -> void:
	for l: String in ["D", "S", "A"]:
		if not mani.has(l) or (mani[l] as PackedVector3Array).is_empty() or _basso(l, fo, pos, sc) >= 0.0:
			continue
		var prima: Vector3 = fo[l]
		var lo := 0.0
		var hi := -1.0
		for i in (4 if l == "A" and presa.has("dx") else 18):      # primo tratto di angolo che basta
			var a := 0.1 * (i + 1)
			fo[l] = _alza(l, prima, a)
			if _basso(l, fo, pos, sc) >= 0.0:
				hi = a
				break
			lo = a
		if hi < 0.0:
			fo[l] = prima
			if l == "A":      # il polso non basta: si alza tutto il braccio
				var br: Vector3 = fo["D"]
				var g := 0.0
				while g < 1.6 and _basso("A", fo, pos, sc) < 0.0:
					g += 0.01
					fo["D"] = _alza("D", br, g)
			if _basso(l, fo, pos, sc) < _sotto:
				_sotto = _basso(l, fo, pos, sc)
				print("   sotto: ", _quale, " ", l, " t=", _ora, " ", snappedf(_sotto, 0.01), " gomito ", fo.get("Da"), " corpo ", fo["C"], " pos ", pos, " polso ", fo["A"], " braccio ", fo["D"])
			continue
		for i in 12:
			var a := (lo + hi) * 0.5
			fo[l] = _alza(l, prima, a)
			if _basso(l, fo, pos, sc) >= 0.0:
				hi = a
			else:
				lo = a
		fo[l] = _alza(l, prima, hi)


func _alza(l: String, v: Vector3, a: float) -> Vector3:
	if l == "A" and presa.has("dx"):
		return _rv(Quaternion(Vector3.RIGHT, -a) * _qv(v))
	return v - Vector3(a, 0, 0) if l == "A" else _rv(Quaternion(Vector3.RIGHT, -a) * _qv(v))


## l'arma nel polso: x = quanto si piega in avanti (0 = dritta in su lungo il braccio, 180 = lo prolunga), z = di lato
func _polso(v: Vector3) -> Basis:
	if presa.has("dx"):
		return Basis(_qv(v))
	return Basis(Vector3.RIGHT, v.x) * Basis(Vector3.BACK, -v.z)


func _posa(p: Dictionary, c: String, amp: float) -> Quaternion:
	var q := Quaternion.from_euler((p.get(c, Vector3.ZERO) as Vector3) * PI / 180.0 * amp)
	if nome == "impiccato" and (c == "D" or c == "S") and p.has("Da") and not p.has("riposo"):
		q = q * Quaternion(Vector3.RIGHT, PI * 0.5)      # le sue braccia a riposo sono gia' tese in avanti
	var l: String = {"Da": "dx", "Sa": "sx"}.get(c, "")
	if presa.has(l) and p.has(c) and not p.has("riposo"):
		q = q * Quaternion(Vector3.RIGHT, float(presa[l]["piega"]))      # chi e' armato a riposo ha gia' il gomito piegato
	return q


## W = dove punta l'arma rispetto alla figura; qui diventa l'angolo del polso
func _polso_verso(p: Dictionary, amp: float) -> Vector3:
	if not p.has("W"):
		return Vector3.ZERO
	var b := Basis(_posa(p, "C", amp)) * Basis(_posa(p, "D", amp))
	if nodi.has("Da"):
		b = b * Basis(_posa(p, "Da", amp))
	var d: Vector3 = b.inverse() * (p["W"] as Vector3).normalized()
	if presa.has("dx"):
		return _rv(_giro_presa(presa["dx"], d))
	var a := atan2(d.z, d.y)
	return Vector3(a + TAU if a < -PI * 0.5 else a, 0, asin(clampf(d.x, -1.0, 1.0)))


## come gira il pugno (e l'arma con lui) perche' il manico punti verso d: il palmo resta sempre verso il polso e
## l'angolo col braccio resta quello che un polso puo' fare
func _giro_presa(pr: Dictionary, d: Vector3) -> Quaternion:
	var e: Vector3 = -(pr["verso"] as Vector3)
	var u: Vector3 = pr["asse"]
	var ang := e.angle_to(d)
	var giusto := clampf(ang, POLSO_MIN, POLSO_MAX)
	if absf(giusto - ang) > 0.0001:
		var perno := e.cross(d)
		if perno.length() < 0.01:
			perno = e.cross(u)
		d = e.rotated(perno.normalized(), giusto)
	return Quaternion((_telaio(d, e) * _telaio(u, e).inverse()).orthonormalized())


## nessuna articolazione gira piu' in fretta di quanto puo' (gradi in un sessantesimo): chi prende o lascia il manico
## ci mette il suo tempo invece di scattare
const GIRO_MAX := {"D": 21.0, "Da": 19.0, "A": 17.0, "S": 17.0, "Sa": 17.0, "PS": 11.0}
var _giri := {}


func _frena(fo: Dictionary, quali: Array, primo: bool) -> void:
	if not presa.has("dx"):
		return
	for c: String in quali:
		if not fo.has(c):
			continue
		var q: Quaternion = fo[c] if c == "PS" else _qv(fo[c])
		if not primo and _giri.has(c):
			var a: float = (_giri[c] as Quaternion).angle_to(q)
			var m := deg_to_rad(float(GIRO_MAX[c]))
			if a > m:
				q = (_giri[c] as Quaternion).slerp(q, m / a)
				fo[c] = q if c == "PS" else _rv(q)
		_giri[c] = q


## nei colpi dall'alto l'arma pesante sta davanti al petto, dove arrivano tutte e due le mani (k = quanto)
func _al_centro(fo: Dictionary, k: float) -> void:
	if not SECONDA.has(nome) or presa.size() < 2 or not (_quale == "pioggia" or _quale == "firma" and nome != "falciatore") or k <= 0.0:
		return
	var td := Transform3D(Basis(_qv(fo["D"])), nodi["D"].position) * Transform3D(Basis(_qv(fo["Da"])), nodi["Da"].position)
	var arma := td * Transform3D(_polso(fo["A"]), nodi["A"].position)
	var lungo: Vector3 = (arma.basis * (presa["dx"]["asse"] as Vector3)).normalized()
	var passo: Vector3 = lungo * float(SECONDA[nome]) * float(presa["dx"]["h"])
	var meta := arma.origin
	var sp_s: Vector3 = nodi["S"].position
	var sp_d: Vector3 = nodi["D"].position
	meta.x = lerpf(sp_s.x, sp_d.x, 0.45)
	var ls: float = (nodi["Sa"].position.length() + (nodi["Sa"].get_node("Pugno_sx") as Node3D).position.length()) * 0.97
	var ld: float = (nodi["Da"].position.length() + (nodi["A"] as Node3D).position.length()) * 0.97
	for i in 6:      # dove arrivano tutte e due
		var vs := meta + passo - sp_s
		if vs.length() > ls:
			meta -= vs.normalized() * (vs.length() - ls)
		var vd := meta - sp_d
		if vd.length() > ld:
			meta -= vd.normalized() * (vd.length() - ld)
	meta = arma.origin.lerp(meta, k)
	var b := _braccio(nodi["D"].position, nodi["Da"].position, nodi["A"].position, meta, Basis(_qv(fo["D"])), 1.0)
	fo["D"] = _rv(Quaternion(b[0]))
	fo["Da"] = _rv(Quaternion(b[1]))
	fo["A"] = _rv(_giro_presa(presa["dx"], ((b[0] as Basis) * (b[1] as Basis)).inverse() * lungo))


## spalla e gomito perche' la mano arrivi a meta: [rotazione del braccio, rotazione dell'avambraccio]
func _braccio(sp: Vector3, a1: Vector3, a2: Vector3, meta: Vector3, ora: Basis, lato: float) -> Array:
	var l1 := a1.length()
	var l2 := a2.length()
	var ax := (meta - sp).normalized()
	var d := clampf(meta.distance_to(sp), absf(l1 - l2) + 0.01, (l1 + l2) * 0.998)
	var gom := ora * a1 + Vector3(0.12 * lato, -0.1, -0.1)      # il gomito resta dalla sua parte, in fuori e in basso
	var pd := (gom - ax * gom.dot(ax)).normalized()
	var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var e1 := ax * a + pd * sqrt(maxf(l1 * l1 - a * a, 0.0))
	var e2 := ax * d - e1
	var nor := -e1.cross(e2).normalized()
	var b1 := (_telaio(e1, nor) * _telaio(a1, Vector3.RIGHT).inverse()).orthonormalized()
	var b2 := (_telaio(e2, nor) * _telaio(a2, Vector3.RIGHT).inverse()).orthonormalized()
	return [b1, (b1.inverse() * b2).orthonormalized()]


## la seconda mano sale sul manico quando ci arriva, e lo lascia quando il colpo si apre troppo
func _unisci(fo: Dictionary, primo: bool) -> void:
	if not SECONDA.has(nome) or not presa.has("sx") or not presa.has("dx"):
		return
	var pu: Node3D = nodi["Sa"].get_node("Pugno_sx")
	var arma := Transform3D(Basis(_qv(fo["D"])), nodi["D"].position) * Transform3D(Basis(_qv(fo["Da"])), nodi["Da"].position) * Transform3D(_polso(fo["A"]), nodi["A"].position)
	var asse: Vector3 = presa["dx"]["asse"]
	var meta: Vector3 = arma * (asse * float(SECONDA[nome]) * float(presa["dx"]["h"]))
	var lungo: Vector3 = arma.basis * asse
	var sp: Vector3 = nodi["S"].position
	var a1: Vector3 = nodi["Sa"].position
	var a2: Vector3 = pu.position
	var l1 := a1.length()
	var l2 := a2.length()
	var dist := sp.distance_to(meta)
	var vuole := 0.0 if _quale == "richiamo" else 1.0 - smoothstep((l1 + l2) * 1.0, (l1 + l2) * 1.3, dist)
	due = vuole if primo else lerpf(due, vuole, 1.0 - exp(-SIM * 16.0))
	_due_media += due
	var qs := _qv(fo["S"])
	var qa := _qv(fo["Sa"])
	var b := _braccio(sp, a1, a2, meta, Basis(qs), -1.0)
	qs = qs.slerp(Quaternion(b[0]), due)
	qa = qa.slerp(Quaternion(b[1]), due)
	fo["S"] = _rv(qs)
	fo["Sa"] = _rv(qa)
	var verso_arma := (Basis(qs) * Basis(qa)).inverse() * lungo
	fo["PS"] = Quaternion.IDENTITY.slerp(_giro_presa(presa["sx"], verso_arma), due)


func _telaio(a: Vector3, b: Vector3) -> Basis:
	var x := a.normalized()
	var y := (b - x * b.dot(x)).normalized()
	return Basis(x, y, x.cross(y))


func _cuoci(chiavi: Array, durata: float, passi := {}, giro := false) -> Animation:
	var kk := chiavi
	if giro:
		kk = []
		for g in [-1, 0, 1]:
			for k: Array in chiavi:
				kk.append([float(k[0]) + g * durata, k[1]])
	var amp: float = st["amp"]
	var can: Array = nodi.keys()
	var tr := {}
	for c: String in can + ["P", "Q"]:
		var l := []
		for k: Array in kk:
			var v: Vector3 = (k[1] as Dictionary).get(c, Vector3.ONE if c == "Q" else Vector3.ZERO)
			if c != "P" and c != "Q":
				v = _polso_verso(k[1], amp) if c == "A" else _rv(_posa(k[1], c, 1.0 if giro else amp))
			l.append([float(k[0]), v, str(k[2]) if k.size() > 2 else ""])
		tr[c] = _traccia(l)
	var x := {}
	var v := {}
	var giri := 3 if giro else 1
	var n := int(roundf(durata / SIM))
	var foto := []
	var tempi := []
	var eu_prima := {}
	for s in range(0, n * giri + 1):
		var t := s * SIM
		var tl := fposmod(t, durata) if giro else t
		var fo := {}
		for c: String in can:
			var m: Array = MASSA[c]
			var meta := _leggi(tr[c], (fposmod(tl - float(m[2]), durata) if giro else maxf(tl - float(m[2]) + ANTICIPO, 0.0)))
			if not x.has(c):
				x[c] = meta if giro else _leggi(tr[c], 0.0)
				v[c] = Vector3.ZERO
			for sub in 4:
				v[c] += ((meta - x[c]) * m[0] * m[0] - v[c] * 2.0 * float(m[1]) * float(m[0])) * SIM * 0.25
				x[c] += v[c] * SIM * 0.25
			fo[c] = x[c]
		var sc := _leggi(tr["Q"], tl)
		if nome == "madre_melme":      # la massa molle oscilla ancora dopo il colpo
			if not x.has("Q"):
				x["Q"] = sc
				v["Q"] = Vector3.ZERO
			for sub in 4:
				v["Q"] += ((sc - x["Q"]) * 19.0 * 19.0 - v["Q"] * 2.0 * 0.32 * 19.0) * SIM * 0.25
				x["Q"] += v["Q"] * SIM * 0.25
			sc = x["Q"]
		var pos := _leggi(tr["P"], tl)
		if not giro and not passi.has("resta"):      # alla fine torna esatto al riposo
			var e := 1.0 - smoothstep(durata - 0.35, durata, t)
			for c in fo:
				fo[c] = (fo[c] as Vector3) * e
			sc = Vector3.ONE.lerp(sc, e)
		# le gambe: i piedi a terra stanno fermi, il corpo non sale oltre quello che le gambe permettono
		var piedi := {}
		for l: String in gambe:
			piedi[l] = _piede(passi, l, tl, durata)
		for giro_i in 10:
			for l: String in gambe:
				var ga: Array = gambe[l]
				var peso: float = piedi[l][2]
				if peso <= 0.0:
					continue
				var lung: float = ((ga[1] as Vector3).length() + (ga[2] as Vector3).length()) * 0.992
				var cav: Vector3 = ga[0] + ga[1] + ga[2] + piedi[l][0]
				var dv: Vector3 = ga[0] + pos - cav
				if dv.length() > lung:
					pos -= dv.normalized() * (dv.length() - lung) * peso
		for l: String in gambe:
			var ga: Array = gambe[l]
			var anca: Vector3 = ga[0] + pos
			var cav: Vector3 = ga[0] + ga[1] + ga[2] + piedi[l][0]
			if float(piedi[l][2]) < 0.0:      # in volo le gambe seguono il corpo, raccolte
				var u := -float(piedi[l][2]) - 1.0
				var raccolta: Vector3 = anca + (ga[1] + ga[2]) * lerpf(1.0, 0.72, sin(PI * u)) + Vector3(0, 0, (0.12 if l == "sx" else -0.12) * sin(PI * u))
				var libero := smoothstep(0.0, 0.18, u) * (1.0 - smoothstep(0.88, 1.0, u))
				cav = cav.lerp(raccolta, libero)
				cav.y = maxf(cav.y, (ga[0] + ga[1] + ga[2]).y)
			var l1: float = (ga[1] as Vector3).length()
			var l2: float = (ga[2] as Vector3).length()
			var dv := cav - anca
			var d := clampf(dv.length(), absf(l1 - l2) + 0.02, (l1 + l2) * 0.999)
			var ax := dv.normalized()
			var ginocchio := Vector3(0, 0, 1)
			var pd := (ginocchio - ax * ginocchio.dot(ax)).normalized()
			var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
			var e1 := ax * a + pd * sqrt(maxf(l1 * l1 - a * a, 0.0))
			var nor := Vector3.RIGHT
			var b1 := _telaio(e1, nor) * _telaio(ga[1], nor).inverse()
			var b2 := _telaio(ax * d - e1, nor) * _telaio(ga[2], nor).inverse()
			fo["G" + l] = [b1, b1.inverse() * b2, b2.inverse() * Basis(Vector3.RIGHT, piedi[l][1])]
			if float(piedi[l][2]) >= 1.0:
				var err: float = (anca + b1 * ga[1] + b2 * ga[2]).distance_to(cav)
				if err > _peggio[0]:
					_peggio = [err, "%.2f" % tl]
		if not giro:
			_ora = tl
			_sopra_terra(fo, pos, sc)
			_al_centro(fo, smoothstep(0.02, 0.26, tl) * (1.0 - smoothstep(durata - 0.75, durata - 0.35, tl)))
		_frena(fo, ["D", "Da", "A"], s == 0)
		_unisci(fo, s == 0)
		_frena(fo, ["S", "Sa", "PS"], s == 0)
		if s >= n * (giri - 1) and (s - n * (giri - 1)) % 2 == 0 or s == n * giri:
			var riga := {"Corpo:position": (nodi["C"] as Node3D).position + pos, "Corpo:scale": sc}
			for c: String in can:
				riga[vie[c] + ":rotation"] = _polso(fo[c]) if c == "A" else Basis(_qv(fo[c]))
			if presa.has("dx") and fo.has("A"):      # il pugno gira con l'arma
				riga[vie["Da"] + "/Pugno_dx:rotation"] = _polso(fo["A"])
			if fo.has("PS"):
				riga[vie["Sa"] + "/Pugno_sx:rotation"] = Basis(fo["PS"])
			for l: String in gambe:
				var gr: Array = fo["G" + l]
				riga["Gamba_%s:position" % l] = (gambe[l][0] as Vector3) + pos
				riga["Gamba_%s:rotation" % l] = gr[0]
				riga["Gamba_%s/Stinco_%s:rotation" % [l, l]] = gr[1]
				riga["Gamba_%s/Stinco_%s/Piede_%s:rotation" % [l, l, l]] = gr[2]
			for q in riga:
				if riga[q] is Basis:
					riga[q] = _euler(riga[q], eu_prima.get(q, Vector3.ZERO))
					eu_prima[q] = riga[q]
			foto.append(riga)
			tempi.append(minf((s - n * (giri - 1)) * SIM, durata))
	if giro:
		foto[-1] = foto[0]
	if presa.has("dx"):
		var salto := 0.0
		var dove := ""
		for i in range(1, foto.size()):
			for q: String in foto[i]:
				if q.contains("Braccio") and presa.has("dx") and q.ends_with("rotation"):
					var g := Quaternion.from_euler(foto[i][q]).angle_to(Quaternion.from_euler(foto[i - 1][q]))
					if g > salto:
						salto = g
						dove = "%s t=%.2f" % [q.get_slice("/", q.get_slice_count("/") - 1), tempi[i]]
		print("   ", _quale, " a due mani: ", snappedf(_due_media / (n * giri + 1), 0.01), "  giro massimo in un trentesimo: ", snappedf(rad_to_deg(salto), 1.0), " ", dove)
	_due_media = 0.0
	var an := Animation.new()
	an.length = durata
	an.loop_mode = Animation.LOOP_LINEAR if giro else Animation.LOOP_NONE
	an.set_meta("impatto", IMPATTO)
	for q: String in foto[0]:
		var ti := an.add_track(Animation.TYPE_VALUE)
		an.track_set_path(ti, NodePath("Verso/" + q))
		an.track_set_interpolation_type(ti, Animation.INTERPOLATION_LINEAR)
		var i := 0
		an.track_insert_key(ti, 0.0, foto[0][q])
		while i < foto.size() - 1:      # solo le chiavi che servono
			var j := i + 1
			while j < foto.size() - 1 and j - i < 14:
				var bene := true
				for m in range(i + 1, j + 1):
					var f: float = (tempi[m] - tempi[i]) / (tempi[j + 1] - tempi[i])
					if (foto[i][q] as Vector3).lerp(foto[j + 1][q], f).distance_to(foto[m][q]) > (0.0015 if q.ends_with("position") else 0.004):
						bene = false
						break
				if not bene:
					break
				j += 1
			an.track_insert_key(ti, tempi[j], foto[j][q])
			i = j
	return an


## gli angoli piu' vicini a quelli del fotogramma prima (due terne danno la stessa rotazione): niente giri di 360 gradi
func _euler(b: Basis, prima: Vector3) -> Vector3:
	var e := b.orthonormalized().get_euler()
	var alt := Vector3(PI - e.x, e.y + PI, e.z + PI)
	var scelta := e
	var meglio := 1e9
	for q: Vector3 in [e, alt]:
		for c in 3:
			q[c] = prima[c] + wrapf(q[c] - prima[c], -PI, PI)
		if q.distance_to(prima) < meglio:
			meglio = q.distance_to(prima)
			scelta = q
	return scelta
