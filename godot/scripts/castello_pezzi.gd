class_name CastelloPezzi
extends RefCounted
## GLI ARREDI DI CASTEL MALORA: una casa vittoriana in lutto (orologi fermi, specchi coperti, bambole, la fotografia dei morti).
## Li usa solo il castello. Come gli altri kit: ogni tipo diventa una cartella di scene in scenes/oggetti/<tipo>/ e da li' in poi
## si modifica in Godot (le scrive interni_rifai.gd -- pezzi=... niente). Origine alla base, fronte verso +Z, schiena al muro.
## Il gioco si guarda dall'alto: contano la sagoma in pianta e cio' che sta sopra.

## tipo -> [nome, ingombro in celle (zero = non blocca), varianti]
const TIPI := {
	"scalone": ["Scalone d'ebano", Vector2i(5, 3), 1], "lampadario_gotico": ["Lampadario di ferro", Vector2i(0, 0), 1], "pendola_gotica": ["Pendola a guglia", Vector2i(1, 1), 1],
	"specchio_lutto": ["Specchio coperto di crespo", Vector2i(1, 1), 2], "manichino_lutto": ["Abito da lutto sul manichino", Vector2i(1, 1), 2], "busto_bendato": ["Busto bendato", Vector2i(1, 1), 3],
	"attaccapanni_lutto": ["Attaccapanni", Vector2i(1, 1), 1], "servo_muto": ["Servo muto", Vector2i(1, 1), 1], "sedia_rotelle": ["Sedia a rotelle di Ottavia", Vector2i(0, 0), 1],
	"divano_velluto": ["Divano da svenimento", Vector2i(2, 1), 2], "poltrona_orecchie": ["Poltrona con le orecchie", Vector2i(1, 1), 2], "sedia_gotica": ["Sedia gotica", Vector2i(1, 1), 1],
	"camino_gotico": ["Camino di marmo nero", Vector2i(3, 1), 1], "tappeto_malora": ["Tappeto persiano", Vector2i(0, 0), 3], "guardaroba_gotico": ["Armadio a guglie", Vector2i(2, 1), 1],
	"tavola_festa": ["Tavola della festa", Vector2i(7, 2), 1], "buffet_campane": ["Credenza con le campane di vetro", Vector2i(3, 1), 1], "trofei": ["Trofei di caccia", Vector2i(0, 0), 2],
	"cucina_ghisa": ["Cucina di ghisa", Vector2i(3, 1), 1], "banco_macellaio": ["Ceppo del macellaio", Vector2i(2, 1), 1], "campanelli_servitu": ["Campanelli della servitu'", Vector2i(0, 0), 1],
	"ganci_carne": ["Quarti appesi", Vector2i(2, 1), 1], "acquaio": ["Acquaio", Vector2i(2, 1), 1],
	"libreria": ["Libreria gotica", Vector2i(2, 1), 3], "scala_chiocciola": ["Scala a chiocciola", Vector2i(2, 2), 1], "mappamondo": ["Mappamondo nero", Vector2i(1, 1), 1],
	"scrittoio_barone": ["Scrittoio del barone", Vector2i(2, 1), 2], "bacheca_farfalle": ["Bacheca delle falene", Vector2i(2, 1), 1],
	"spinetta": ["Spinetta con le canne", Vector2i(2, 1), 1], "arpa": ["Arpa con le corde rotte", Vector2i(1, 1), 1], "grammofono": ["Grammofono", Vector2i(1, 1), 1], "bambola": ["Bambola di porcellana", Vector2i(0, 0), 4],
	"ritratto": ["Ritratto dei Malora", Vector2i(0, 0), 5], "corona_capelli": ["Corona di capelli sotto vetro", Vector2i(1, 1), 1],
	"altare_gotico": ["Altare con le guglie", Vector2i(3, 1), 1], "banco_gotico": ["Banco della cappella", Vector2i(3, 1), 1], "candeliere_alto": ["Candeliere da veglia", Vector2i(1, 1), 1],
	"confessionale_nero": ["Confessionale nero", Vector2i(2, 1), 1], "madonna_velata": ["Statua velata di pizzo", Vector2i(1, 1), 1],
	"letto_governante": ["Letto della governante", Vector2i(1, 2), 1], "macchina_cucire": ["Macchina da cucire", Vector2i(2, 1), 1], "gabbia_canarino": ["Gabbia del canarino", Vector2i(1, 1), 1], "stufa_malora": ["Stufa accesa", Vector2i(1, 1), 1],
	"letto_baldacchino": ["Letto a baldacchino nero", Vector2i(2, 3), 1], "toeletta": ["Toeletta con lo specchio coperto", Vector2i(2, 1), 1], "baule_viaggio": ["Baule", Vector2i(2, 1), 1],
	"letto_velo": ["Letto di Ottavia col velo", Vector2i(2, 2), 1], "casa_bambole": ["Casa delle bambole", Vector2i(2, 1), 1], "cavallo_dondolo": ["Cavallo a dondolo", Vector2i(0, 0), 1], "carrozzina": ["Carrozzina nera", Vector2i(1, 1), 1],
	"teatrino": ["Teatrino dei burattini", Vector2i(2, 1), 1], "giocattoli": ["Cubi e soldatini", Vector2i(0, 0), 2], "disegni_gesso": ["Disegni col gesso", Vector2i(0, 0), 1], "tavolino_te": ["Il te' delle bambole", Vector2i(1, 1), 1],
	"letto_medico": ["Letto con le cinghie", Vector2i(1, 2), 1], "macchina_fotografica": ["Macchina fotografica sul treppiede", Vector2i(1, 1), 1], "posa_morto": ["In posa per l'ultimo ritratto", Vector2i(1, 1), 1], "armadio_medico": ["Armadio del medico", Vector2i(2, 1), 1],
	"orologi_muro": ["Orologi fermi", Vector2i(0, 0), 2], "pelle_orso": ["Pelle d'orso", Vector2i(0, 0), 1], "cassaforte": ["Cassaforte", Vector2i(1, 1), 1],
	"orologio_malora": ["L'orologio che ferma l'ora", Vector2i(5, 2), 1], "pesi_catene": ["Pesi e catene", Vector2i(1, 1), 1], "ingranaggi_torre": ["Ruote della torre", Vector2i(2, 1), 2],
	"rastrelliera_vini": ["Bottiglie coperte di cera", Vector2i(2, 1), 1], "botti_vino": ["Botti", Vector2i(2, 1), 1], "bare_impilate": ["Bare impilate", Vector2i(2, 1), 1], "carbone": ["Mucchio di carbone", Vector2i(2, 1), 1], "scala_cantina": ["Scala della botola", Vector2i(1, 1), 1],
	"sangue_malora": ["Sangue: pozza, trascinamento, mani", Vector2i(0, 0), 3], "scritta_dorme": ["DORME, scritto per terra", Vector2i(0, 0), 1],
	"colonna_gotica": ["Colonna a fascio", Vector2i(1, 1), 1], "vestito_galleggia": ["Un vestito nell'acqua", Vector2i(0, 0), 1],
	"angelo_piangente": ["Angelo che si copre gli occhi", Vector2i(1, 1), 2], "tomba_ringhiera": ["Tomba con la ringhiera", Vector2i(3, 2), 2], "bara_bimba": ["Bara bianca", Vector2i(2, 1), 1], "fiori_secchi": ["Corone di fiori secchi", Vector2i(0, 0), 3],
}
const LUCI := {"lampadario_gotico": [1.7, Color(1.0, 0.68, 0.36)], "camino_gotico": [2.0, Color(1.0, 0.46, 0.18)], "tavola_festa": [1.15, Color(1.0, 0.62, 0.32)], "cucina_ghisa": [1.4, Color(1.0, 0.42, 0.16)],
	"altare_gotico": [1.4, Color(1.0, 0.6, 0.32)], "candeliere_alto": [1.0, Color(1.0, 0.66, 0.36)], "stufa_malora": [1.9, Color(1.0, 0.55, 0.26)], "scrittoio_barone": [1.0, Color(0.55, 1.0, 0.55)], "spinetta": [0.9, Color(1.0, 0.66, 0.4)],
	"orologio_malora": [1.6, Color(0.5, 0.78, 1.0)], "bara_bimba": [1.3, Color(0.72, 0.84, 1.0)], "buffet_campane": [0.8, Color(1.0, 0.66, 0.36)]}
## stesi a terra a strati sottili: il tremolio del segno li farebbe sfarfallare
const PIATTI := ["tappeto_malora", "disegni_gesso", "sangue_malora", "scritta_dorme"]
## quelli rifatti pezzo per pezzo nella grafica nuova (CastelloInciso, salvati in scenes/oggetti_nuovi/)
static var NUOVI: Array = TIPI.keys().filter(func(t: String) -> bool: return not t in ["disegni_gesso", "angelo_piangente", "tomba_ringhiera"])

const EBANO := Color(0.13, 0.08, 0.07)
const MOGANO := Color(0.2, 0.08, 0.05)
const OTTONE := Color(0.5, 0.36, 0.13)
const FERRO := Color(0.12, 0.12, 0.135)
const NERO := Color(0.016, 0.014, 0.02)
const LINO := Color(0.44, 0.41, 0.37)
const SETA := Color(0.075, 0.065, 0.095)      # crespo da lutto
const SANGUE := Color(0.22, 0.03, 0.045)
const PORCELLANA := Color(0.62, 0.56, 0.52)
const MARMO := Color(0.4, 0.4, 0.42)
const MARMO_NERO := Color(0.09, 0.09, 0.105)
const PIOMBO := Color(0.24, 0.26, 0.3)
const VETRO := Color(0.15, 0.19, 0.22)


# ------------------------------------------------------------------ attrezzi
static func b(o: W3DBuilder, p: Vector3, s: Vector3, c: Color, g := Vector3.ZERO) -> void:
	InterniPezzi.b(o, p, s, c, g, 0.05)


static func ci(o: W3DBuilder, p: Vector3, rb: float, rt: float, h: float, c: Color, seg := 8, g := Vector3.ZERO) -> void:
	InterniPezzi.ci(o, p, rb, rt, h, c, seg, g)


static func pl(o: W3DBuilder, p: Vector3, r: Vector3, c: Color, seg := 8, rings := 5) -> void:
	o.palla(p, r, c, seg, rings)


static func k(c: Color, f: float) -> Color:
	return InterniPezzi.k(c, f)


static func cero(o: W3DBuilder, p: Vector3, h: float, acceso := true) -> void:
	if o is CastelloInciso:
		(o as CastelloInciso).cero(p, h)
	else:
		ci(o, p, 0.05, 0.04, h, Color(0.5, 0.45, 0.34), 6)
	if acceso:
		InterniPezzi.fiamma(o, p + Vector3(0, h, 0), 0.16)


static func luce(p: Vector3) -> void:
	InterniPezzi.luce(p)


static func asta(o: W3DBuilder, a: Vector3, c: Vector3, w: float, col: Color) -> void:
	InterniPezzi.lama(o, a, c, w, col)


## una lastra in piedi (contorno x, y), girata di g gradi
static func la(o: W3DBuilder, p: Vector3, cont: Array, sp: float, c: Color, g := Vector3.ZERO) -> void:
	o.lastra(Transform3D(Basis.from_euler(g * PI / 180.0), p), cont, sp, c)


static func arco(w: float, a: float) -> Array:
	return CastelloStile.arco(w, a, 3)


## stoffa che cade: un cono a pieghe, col sopra morbido
static func telo(o: W3DBuilder, p: Vector3, rx: float, rz: float, h: float, col: Color, sopra := 0.5, pieghe := 9) -> void:
	if o is CastelloInciso:
		(o as CastelloInciso).telo(p, rx, rz, h, col, sopra, pieghe)
		return
	var n := pieghe * 2
	var ph := o.rn.randf() * 6.0
	for i in n:
		var pt: Array = []
		for q: int in [i, i + 1]:
			var a := TAU * q / n
			var f := 1.0 if q % 2 == 0 else 0.8
			f += 0.06 * sin(a * 3.0 + ph)
			pt.append(Vector3(p.x + cos(a) * rx * f, p.y, p.z + sin(a) * rz * f))
			pt.append(Vector3(p.x + cos(a) * rx * sopra, p.y + h, p.z + sin(a) * rz * sopra))
		var tn := k(col, 1.3 if i % 2 == 0 else 0.72)
		o.quad(pt[0], pt[2], pt[3], pt[1], tn)
		o.tri(p + Vector3(0, h * 1.06, 0), pt[1], pt[3], k(col, 1.15))


static func guglia(o: W3DBuilder, p: Vector3, h: float, r: float, c: Color) -> void:
	b(o, p + Vector3(0, r * 0.4, 0), Vector3(r * 2.2, r * 0.8, r * 2.2), c)
	o.shard(p + Vector3(0, r * 0.4, 0), p + Vector3(0, h, 0), r, r, k(c, 1.25), 0.2, 0.0, 0.0)


## una testa di porcellana girata un poco all'insu': dall'alto si vede che guarda
static func volto(o: W3DBuilder, p: Vector3, s: float, capelli: Color, c := PORCELLANA) -> void:
	if o is CastelloInciso:
		(o as CastelloInciso).volto(p, s, capelli, c)
		return
	pl(o, p, Vector3(s, s * 1.12, s), c, 9, 6)
	pl(o, p + Vector3(0, s * 0.35, -s * 0.38), Vector3(s * 1.12, s * 0.98, s * 0.95), capelli, 9, 6)
	for x in [-1.0, 1.0]:
		pl(o, p + Vector3(x * s * 0.4, s * 0.28, s * 0.84), Vector3(s * 0.25, s * 0.3, s * 0.16), NERO, 6, 4)
		pl(o, p + Vector3(x * s * 1.05, -s * 0.2, -s * 0.2), Vector3(s * 0.32, s * 0.6, s * 0.34), capelli, 6, 4)
	b(o, p + Vector3(0, -s * 0.38, s * 0.92), Vector3(s * 0.26, s * 0.12, s * 0.12), SANGUE)


# ------------------------------------------------------------------ atrio e passaggi
static func _scalone(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	for i in 9:
		var z := 1.36 - i * 0.32
		var h := 0.18 + i * 0.22
		b(o, Vector3(0, h * 0.5, z - 0.02), Vector3(4.3 - 0.1 * i, h, 0.34), k(EBANO, 0.85 + 0.09 * i))
		b(o, Vector3(0, h + 0.012, z), Vector3(1.7, 0.03, 0.35), k(SANGUE, 0.75 + 0.09 * i))
		for s in [-1.0, 1.0]:
			b(o, Vector3(s * 0.9, h + 0.015, z), Vector3(0.08, 0.03, 0.35), k(OTTONE, 0.85))
			var x: float = s * (2.14 - 0.05 * i)
			ci(o, Vector3(x, h, z), 0.05, 0.04, 0.8, k(EBANO, 1.8), 6)
			o.shard(Vector3(x, h + 0.86, z), Vector3(x, h + 1.12, z), 0.05, 0.05, k(OTTONE, 0.9), 0.3, 0.0, 0.0)
	for s in [-1.0, 1.0]:
		o.tubo([Vector3(s * 2.14, 1.0, 1.4), Vector3(s * 1.95, 1.9, 0.1), Vector3(s * 1.74, 2.78, -1.24)], [0.09, 0.08, 0.08], 6, k(EBANO, 2.2), 0.0)
		b(o, Vector3(s * 2.2, 0.6, 1.36), Vector3(0.5, 1.2, 0.5), k(EBANO, 1.4))      # un angelo nero regge ogni lume
		telo(o, Vector3(s * 2.2, 1.2, 1.36), 0.24, 0.22, 0.62, k(FERRO, 1.3), 0.4, 6)
		pl(o, Vector3(s * 2.2, 1.95, 1.38), Vector3(0.12, 0.14, 0.12), k(FERRO, 1.6), 7, 5)
		for q in [-1.0, 1.0]:
			la(o, Vector3(s * 2.2 + q * 0.1, 1.5, 1.2), [Vector2(0, 0), Vector2(q * 0.42, 0.2), Vector2(q * 0.5, 0.62), Vector2(q * 0.14, 0.5)], 0.05, k(FERRO, 1.5), Vector3(-35, q * -18, 0))


static func _lampadario_gotico(o: W3DBuilder, _r: RandomNumberGenerator) -> void:      # due corone di ferro; appeso alto, ci si passa sotto
	for e in [[1.05, 2.3, 8], [0.5, 2.62, 4]]:
		var n := 16
		for i in n:
			var a := TAU * i / n
			var c := TAU * (i + 1) / n
			asta(o, Vector3(cos(a) * e[0], e[1], sin(a) * e[0]), Vector3(cos(c) * e[0], e[1], sin(c) * e[0]), 0.04, k(FERRO, 1.5))
		for i in int(e[2]):
			var a := TAU * i / float(e[2])
			var p := Vector3(cos(a) * e[0], e[1], sin(a) * e[0])
			ci(o, p, 0.04, 0.1, 0.07, k(OTTONE, 0.9), 7)
			cero(o, p + Vector3(0, 0.07, 0), 0.17, i % 5 != 3)
			o.shard(p, p - Vector3(0, 0.3, 0), 0.05, 0.05, FERRO, 0.3, 0.0, 0.0)
			asta(o, p, Vector3(0, 2.95, 0), 0.018, FERRO)
	asta(o, Vector3(0, 2.2, 0), Vector3(0, 3.1, 0), 0.05, FERRO)
	luce(Vector3(0, 2.0, 0))


static func _pendola_gotica(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.25, 0), Vector3(0.84, 0.5, 0.66), k(EBANO, 1.2))
	b(o, Vector3(0, 1.1, 0), Vector3(0.6, 1.3, 0.5), EBANO)
	la(o, Vector3(0, 0.55, 0.26), arco(0.4, 1.1), 0.04, NERO)
	asta(o, Vector3(0, 1.5, 0.3), Vector3(0.09, 0.85, 0.3), 0.02, OTTONE)
	pl(o, Vector3(0.09, 0.8, 0.31), Vector3(0.1, 0.1, 0.03), k(OTTONE, 1.3), 9, 4)
	b(o, Vector3(0, 1.98, 0), Vector3(0.8, 0.62, 0.6), k(EBANO, 1.3), Vector3(-14, 0, 0))
	ci(o, Vector3(0, 1.98, 0.27), 0.27, 0.27, 0.06, k(LINO, 1.2), 14, Vector3(66, 0, 0))
	b(o, Vector3(-0.005, 2.09, 0.36), Vector3(0.035, 0.03, 0.2), NERO, Vector3(-24, 0, 0))
	la(o, Vector3(0, 2.28, 0), arco(0.86, 0.72), 0.3, k(EBANO, 1.5), Vector3(-12, 0, 0))
	for s in [-1.0, 1.0]:
		guglia(o, Vector3(s * 0.38, 2.28, 0.12), 0.6, 0.07, k(EBANO, 1.8))
	guglia(o, Vector3(0, 2.9, -0.1), 0.35, 0.05, OTTONE)


static func _specchio_lutto(o: W3DBuilder, r: RandomNumberGenerator) -> void:      # in casa di un morto gli specchi si coprono
	la(o, Vector3(0, 0.1, -0.12), arco(1.0, 2.3), 0.12, k(OTTONE, 0.85), Vector3(-9, 0, 0))
	la(o, Vector3(0, 0.22, -0.03), arco(0.76, 2.0), 0.08, Color(0.13, 0.16, 0.2), Vector3(-9, 0, 0))
	var x := -0.1 + 0.2 * r.randf()
	o.lattice(Vector3(-0.6, 2.25, -0.34), Vector3(0.6, 2.38, -0.34), Vector3(-0.66, 0.55, 0.16), Vector3(0.62 + x, 0.25, 0.2), 6, 4, k(SETA, 1.5), 0.35, 0.06, Vector3(0, 0, 1))
	for i in 5:
		o.tubo([Vector3(-0.5 + i * 0.25, 2.3, -0.24), Vector3(-0.5 + i * 0.26, 1.2, 0.08), Vector3(-0.56 + i * 0.28, 0.04, 0.3 + 0.06 * (i % 2))], [0.05, 0.07, 0.1], 5, k(SETA, 1.0 + 0.8 * (i % 2)))
	pl(o, Vector3(0, 2.45, -0.3), Vector3(0.17, 0.12, 0.12), k(SANGUE, 1.2), 7, 4)


static func _manichino_lutto(o: W3DBuilder, r: RandomNumberGenerator) -> void:      # una signora senza testa, col velo appoggiato lo stesso
	telo(o, Vector3(0, 0, -0.03), 0.52, 0.46, 1.0, SETA, 0.3, 10)
	telo(o, Vector3(0, 0, -0.26), 0.4, 0.34, 0.62, k(SETA, 1.5), 0.35, 7)
	pl(o, Vector3(0, 1.22, 0), Vector3(0.2, 0.3, 0.16), k(SETA, 1.6), 9, 6)
	for s in [-1.0, 1.0]:
		pl(o, Vector3(s * 0.23, 1.38, 0), Vector3(0.12, 0.14, 0.12), k(SETA, 1.9), 7, 5)
		o.tubo([Vector3(s * 0.26, 1.36, 0), Vector3(s * 0.32, 1.1, 0.12), Vector3(s * 0.08, 0.98, 0.26)], [0.08, 0.06, 0.045], 6, k(SETA, 1.3))
	ci(o, Vector3(0, 1.48, 0), 0.07, 0.06, 0.16, k(LINO, 0.7), 8)
	pl(o, Vector3(0, 1.66, 0), Vector3(0.06, 0.05, 0.06), OTTONE, 7, 4)
	if r.randf() < 0.6:
		telo(o, Vector3(0, 1.2, -0.05), 0.4, 0.36, 0.62, Color(0.12, 0.11, 0.15), 0.2, 8)
	pl(o, Vector3(0.1, 1.0, 0.28), Vector3(0.09, 0.08, 0.08), k(SANGUE, 1.2), 6, 4)


static func _busto_bendato(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.1, 0), Vector3(0.78, 0.2, 0.78), MARMO_NERO)
	ci(o, Vector3(0, 0.2, 0), 0.27, 0.23, 0.85, k(MARMO_NERO, 1.5), 8)
	b(o, Vector3(0, 1.1, 0), Vector3(0.64, 0.12, 0.64), k(MARMO_NERO, 1.2))
	var m := k(MARMO, 1.05)
	pl(o, Vector3(0, 1.34, 0), Vector3(0.36, 0.2, 0.22), m, 9, 5)
	ci(o, Vector3(0, 1.42, 0), 0.1, 0.09, 0.18, m, 8)
	pl(o, Vector3(0, 1.74, 0.03), Vector3(0.17, 0.21, 0.19), m, 9, 6)
	pl(o, Vector3(0, 1.86, -0.05), Vector3(0.19, 0.14, 0.19), k(m, 0.72), 8, 5)
	b(o, Vector3(0, 1.71, 0.17), Vector3(0.08, 0.1, 0.12), m)
	b(o, Vector3(0, 1.79, 0.05), Vector3(0.39, 0.11, 0.36), SETA, Vector3(0, 0, r.randf_range(-6, 6)))
	o.tubo([Vector3(0.1, 1.79, -0.14), Vector3(0.2, 1.55, -0.24), Vector3(0.14, 1.3, -0.27)], [0.05, 0.05, 0.03], 5, k(SETA, 1.4))
	o.tubo([Vector3(-0.09, 1.76, 0.2), Vector3(-0.1, 1.6, 0.23), Vector3(-0.1, 1.42, 0.24)], [0.022, 0.02, 0.025], 4, k(SANGUE, 0.9))


static func _attaccapanni_lutto(o: W3DBuilder, _r: RandomNumberGenerator) -> void:      # al buio e' un uomo in piedi
	for i in 3:
		var a := TAU * i / 3.0
		asta(o, Vector3(0, 0.3, 0), Vector3(cos(a) * 0.38, 0.0, sin(a) * 0.38), 0.045, EBANO)
	asta(o, Vector3(0, 0.1, 0), Vector3(0, 2.1, 0), 0.05, k(EBANO, 1.4))
	telo(o, Vector3(0, 0.35, 0.03), 0.42, 0.3, 1.3, Color(0.065, 0.06, 0.075), 0.62, 8)
	pl(o, Vector3(0, 1.66, 0.03), Vector3(0.34, 0.14, 0.2), Color(0.09, 0.08, 0.1), 9, 5)
	for s in [-1.0, 1.0]:
		o.tubo([Vector3(s * 0.32, 1.6, 0.03), Vector3(s * 0.42, 1.1, 0.08), Vector3(s * 0.36, 0.68, 0.14)], [0.1, 0.085, 0.07], 6, Color(0.075, 0.07, 0.085))
		pl(o, Vector3(s * 0.36, 0.62, 0.15), Vector3(0.05, 0.08, 0.05), k(LINO, 0.8), 6, 4)
	ci(o, Vector3(0, 2.0, 0.03), 0.31, 0.31, 0.03, NERO, 14)
	ci(o, Vector3(0, 2.02, 0.03), 0.18, 0.2, 0.34, Color(0.05, 0.045, 0.06), 12)
	ci(o, Vector3(0, 2.03, 0.03), 0.19, 0.192, 0.07, SANGUE, 12)


static func _servo_muto(o: W3DBuilder, _r: RandomNumberGenerator) -> void:      # il cameriere di legno: regge il vassoio e sorride
	b(o, Vector3(0, 0.07, 0), Vector3(0.66, 0.14, 0.66), EBANO)
	for s in [-1.0, 1.0]:
		ci(o, Vector3(s * 0.1, 0.14, -0.05), 0.07, 0.09, 0.66, NERO, 6)
		o.tubo([Vector3(s * 0.23, 1.3, -0.05), Vector3(s * 0.3, 1.02, 0.02), Vector3(s * 0.2, 1.02, 0.3)], [0.07, 0.06, 0.05], 6, Color(0.05, 0.045, 0.055))
	pl(o, Vector3(0, 1.1, -0.06), Vector3(0.23, 0.38, 0.17), Color(0.055, 0.05, 0.06), 9, 6)
	b(o, Vector3(0, 1.2, 0.1), Vector3(0.14, 0.34, 0.05), LINO)
	volto(o, Vector3(0, 1.64, -0.02), 0.16, k(MOGANO, 0.5), Color(0.5, 0.36, 0.24))
	ci(o, Vector3(0, 1.06, 0.38), 0.3, 0.32, 0.04, k(PIOMBO, 1.7), 14)
	pl(o, Vector3(0, 1.1, 0.38), Vector3(0.17, 0.17, 0.17), k(PIOMBO, 2.0), 10, 5)
	pl(o, Vector3(0, 1.28, 0.38), Vector3(0.035, 0.04, 0.035), OTTONE, 6, 4)


static func _sedia_rotelle(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	for s in [-1.0, 1.0]:
		for q in 2:
			var ra: float = [0.4, 0.17][q]
			var z: float = [-0.08, 0.42][q]
			var n := 14
			for i in n:
				var a := TAU * i / n
				var c := TAU * (i + 1) / n
				asta(o, Vector3(s * 0.37, ra + sin(a) * ra, z + cos(a) * ra), Vector3(s * 0.37, ra + sin(c) * ra, z + cos(c) * ra), 0.032, k(FERRO, 1.6))
			for i in 4:
				var a := PI * i / 4.0
				asta(o, Vector3(s * 0.37, ra + sin(a) * ra, z + cos(a) * ra), Vector3(s * 0.37, ra - sin(a) * ra, z - cos(a) * ra), 0.012, OTTONE)
		b(o, Vector3(s * 0.29, 0.78, 0.05), Vector3(0.08, 0.06, 0.52), k(EBANO, 1.8))
	b(o, Vector3(0, 0.52, 0.04), Vector3(0.52, 0.09, 0.52), k(EBANO, 1.4))
	b(o, Vector3(0, 0.6, 0.06), Vector3(0.44, 0.08, 0.44), k(SANGUE, 1.1))
	b(o, Vector3(0, 0.98, -0.26), Vector3(0.52, 0.86, 0.06), Color(0.32, 0.23, 0.13), Vector3(-12, 0, 0))
	for i in 5:
		b(o, Vector3(-0.2 + i * 0.1, 0.98, -0.22), Vector3(0.018, 0.8, 0.03), k(EBANO, 1.2), Vector3(-12, 0, 0))
	b(o, Vector3(0, 0.18, 0.5), Vector3(0.44, 0.04, 0.2), k(EBANO, 1.6))
	b(o, Vector3(0.1, 0.67, 0.12), Vector3(0.36, 0.05, 0.36), k(LINO, 0.95), Vector3(0, 14, 0))      # la coperta, piegata


static func _divano_velluto(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var v: Color = [Color(0.2, 0.03, 0.05), Color(0.06, 0.12, 0.1)][r.randi() % 2]
	b(o, Vector3(0, 0.28, 0.02), Vector3(1.8, 0.14, 0.72), k(EBANO, 1.5))
	for x in [-0.8, 0.8]:
		for z in [-0.28, 0.32]:
			ci(o, Vector3(x, 0, z), 0.04, 0.07, 0.24, EBANO, 6)
	b(o, Vector3(0.05, 0.44, 0.06), Vector3(1.66, 0.2, 0.62), v)
	for i in 5:      # il capitonne'
		for q in 2:
			pl(o, Vector3(-0.6 + i * 0.33, 0.54, -0.08 + q * 0.3), Vector3(0.18, 0.06, 0.16), k(v, 1.35), 6, 4)
	var cont: Array = [Vector2(-0.9, 0), Vector2(0.9, 0), Vector2(0.86, 0.22), Vector2(0.2, 0.3), Vector2(-0.4, 0.62), Vector2(-0.88, 0.66)]
	la(o, Vector3(0, 0.44, -0.3), cont, 0.16, k(v, 1.15), Vector3(-10, 0, 0))
	la(o, Vector3(0, 0.46, -0.37), cont.map(func(q): return q * 1.06), 0.07, k(EBANO, 2.0), Vector3(-10, 0, 0))
	o.tubo([Vector3(-0.84, 0.72, -0.24), Vector3(-0.86, 0.74, 0.32)], [0.16, 0.16], 8, k(v, 1.2))
	pl(o, Vector3(-0.6, 0.68, 0.06), Vector3(0.18, 0.09, 0.2), k(LINO, 0.8), 7, 4)
	pl(o, Vector3(-0.58, 0.75, 0.08), Vector3(0.09, 0.03, 0.08), k(SANGUE, 0.8), 6, 3)


static func _poltrona_orecchie(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var v: Color = [Color(0.17, 0.05, 0.04), Color(0.07, 0.11, 0.09)][r.randi() % 2]
	b(o, Vector3(0, 0.3, 0.02), Vector3(0.78, 0.3, 0.74), v)
	pl(o, Vector3(0, 0.5, 0.1), Vector3(0.32, 0.1, 0.32), k(v, 1.4), 8, 4)
	la(o, Vector3(0, 0.4, -0.27), [Vector2(-0.38, 0), Vector2(0.38, 0), Vector2(0.4, 0.8), Vector2(0.2, 0.98), Vector2(-0.2, 0.98), Vector2(-0.4, 0.8)], 0.16, k(v, 1.15), Vector3(-10, 0, 0))
	for s in [-1.0, 1.0]:
		b(o, Vector3(s * 0.4, 1.02, -0.18), Vector3(0.1, 0.5, 0.3), k(v, 1.25), Vector3(-10, 0, 0))
		o.tubo([Vector3(s * 0.4, 0.66, -0.2), Vector3(s * 0.41, 0.66, 0.36)], [0.1, 0.11], 7, k(v, 1.35))
		ci(o, Vector3(s * 0.32, 0, 0.32), 0.03, 0.06, 0.16, EBANO, 6)
	for i in 5:
		pl(o, Vector3(-0.2 + 0.2 * (i % 3), 0.85 + 0.2 * floorf(i / 3.0), -0.18), Vector3(0.03, 0.03, 0.03), OTTONE, 5, 3)
	b(o, Vector3(0.0, 1.36, -0.34), Vector3(0.42, 0.05, 0.24), LINO, Vector3(-10, 0, 0))      # il centrino


static func _sedia_gotica(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	for x in [-0.22, 0.22]:
		for z in [-0.22, 0.24]:
			ci(o, Vector3(x, 0, z), 0.035, 0.045, 0.44, EBANO, 5)
	b(o, Vector3(0, 0.47, 0.01), Vector3(0.56, 0.09, 0.56), k(EBANO, 1.6))
	pl(o, Vector3(0, 0.52, 0.02), Vector3(0.24, 0.07, 0.24), k(SANGUE, 1.1), 8, 4)
	la(o, Vector3(0, 0.5, -0.25), arco(0.54, 1.25), 0.07, k(EBANO, 1.5), Vector3(-7, 0, 0))
	la(o, Vector3(0, 0.62, -0.21), arco(0.3, 0.9), 0.04, NERO, Vector3(-7, 0, 0))
	for s in [-1.0, 1.0]:
		guglia(o, Vector3(s * 0.26, 1.1, -0.32), 0.4, 0.045, k(EBANO, 2.0))


static func _camino_gotico(o: W3DBuilder, _r: RandomNumberGenerator) -> void:      # una bocca: il focolare e' la gola
	b(o, Vector3(0, 0.05, 0.12), Vector3(2.9, 0.1, 0.76), k(MARMO_NERO, 0.9))
	b(o, Vector3(0, 0.85, -0.26), Vector3(2.7, 1.7, 0.44), MARMO_NERO)
	la(o, Vector3(0, 0.1, 0.0), arco(1.5, 1.35), 0.12, k(MARMO_NERO, 2.0))
	la(o, Vector3(0, 0.1, 0.05), arco(1.24, 1.16), 0.1, NERO)
	for s in [-1.0, 1.0]:
		for q in 2:
			ci(o, Vector3(s * (0.98 + q * 0.26), 0.1, 0.06), 0.09, 0.08, 1.45, k(MARMO_NERO, 1.8), 7)
		pl(o, Vector3(s * 1.1, 1.74, 0.16), Vector3(0.13, 0.14, 0.14), k(MARMO, 0.8), 7, 5)      # i mascheroni che reggono la mensola
		b(o, Vector3(s * 1.1, 1.7, 0.29), Vector3(0.08, 0.06, 0.04), NERO)
		guglia(o, Vector3(s * 1.32, 1.96, -0.2), 0.8, 0.09, k(MARMO_NERO, 1.8))
	b(o, Vector3(0, 1.9, -0.06), Vector3(2.9, 0.14, 0.78), k(MARMO_NERO, 1.7))
	b(o, Vector3(0, 1.98, 0.14), Vector3(1.9, 0.02, 0.4), k(SETA, 1.3))
	for i in 7:
		o.shard(Vector3(-0.75 + i * 0.25, 1.98, 0.34), Vector3(-0.75 + i * 0.25, 1.72, 0.36), 0.1, 0.02, k(SETA, 1.6), 0.1, 0.0, 0.0)
	pl(o, Vector3(0, 2.12, -0.06), Vector3(0.2, 0.17, 0.14), k(EBANO, 1.4), 8, 5)      # orologio da mensola, fermo
	ci(o, Vector3(0, 2.13, 0.04), 0.12, 0.12, 0.05, LINO, 10, Vector3(60, 0, 0))
	for s in [-1.0, 1.0]:
		ci(o, Vector3(s * 0.62, 1.97, -0.04), 0.08, 0.05, 0.1, OTTONE, 7)
		cero(o, Vector3(s * 0.62, 2.05, -0.04), 0.24, s > 0.0)
	for i in 4:
		o.tubo([Vector3(-0.4 + i * 0.24, 0.16, 0.1), Vector3(-0.3 + i * 0.2, 0.22, 0.32)], [0.08, 0.07], 6, Color(0.07, 0.035, 0.03))
	for i in 5:
		InterniPezzi.fiamma(o, Vector3(-0.36 + i * 0.18, 0.2, 0.2), 0.42 + 0.2 * (i % 2), Color(0.9, 0.3, 0.08, 0.35))
	for i in 9:      # il parafuoco, a lance
		o.shard(Vector3(-0.8 + i * 0.2, 0.1, 0.46), Vector3(-0.8 + i * 0.2, 0.48, 0.46), 0.025, 0.025, k(OTTONE, 0.8), 0.6, 0.0, 0.0)
	b(o, Vector3(0, 0.32, 0.46), Vector3(1.7, 0.03, 0.03), OTTONE)
	luce(Vector3(0, 1.1, 1.0))


static func _tappeto_malora(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var q := r.randi() % 3
	var c: Color = [Color(0.19, 0.03, 0.045), Color(0.05, 0.075, 0.13), Color(0.13, 0.05, 0.11)][q]
	var w: float = [3.6, 2.4, 2.2][q]
	var z: float = [2.5, 1.8, 1.5][q]
	if o is CastelloInciso:
		(o as CastelloInciso).tappeto(w, z, c)
		return
	o.mat = W3DBuilder.M_PLAIN
	var strato := func(m: float, y: float, col: Color) -> void: InterniStile._q(o, -w + m, -z + m, w - m, z - m, y, col)
	strato.call(0.0, 0.05, k(c, 0.45))
	strato.call(0.1, 0.055, k(OTTONE, 0.55))
	strato.call(0.16, 0.06, k(c, 0.62))
	var n := roundi((w * 2.0 - 0.7) / 0.44)
	for s in [-1.0, 1.0]:
		for i in n:
			CastelloStile.piano(o, CastelloStile.cerchio(0.13, 8, 0.07), 0.066, k(OTTONE, 0.75), Transform2D(0, Vector2(-w + 0.57 + i * 0.44, s * (z - 0.37))))
		for i in roundi((z * 2.0 - 1.1) / 0.44):
			CastelloStile.piano(o, CastelloStile.cerchio(0.13, 8, 0.07), 0.066, k(OTTONE, 0.75), Transform2D(0, Vector2(s * (w - 0.37), -z + 0.8 + i * 0.44)))
	strato.call(0.58, 0.07, k(OTTONE, 0.5))
	strato.call(0.63, 0.075, c)
	var cw := w - 0.63
	var cz := z - 0.63
	for sx in [-1.0, 1.0]:      # gli angoli
		for sz in [-1.0, 1.0]:
			CastelloStile.piano(o, [Vector2(sx * cw, sz * cz), Vector2(sx * cw * 0.45, sz * cz), Vector2(sx * cw * 0.7, sz * cz * 0.72), Vector2(sx * cw, sz * cz * 0.3)], 0.08, k(c, 0.45))
	var med: Array = []
	for i in 32:
		var a := TAU * i / 32.0
		med.append(Vector2(cos(a) * cw * 0.72, sin(a) * cz * 0.84) * (1.0 if i % 2 == 0 else 0.86))
	CastelloStile.piano(o, med, 0.086, k(OTTONE, 0.55))
	CastelloStile.piano(o, med.map(func(v): return v * 0.93), 0.092, k(c, 0.5))
	CastelloStile.piano(o, med.map(func(v): return v * 0.62), 0.098, k(c, 1.6))
	CastelloStile.piano(o, med.map(func(v): return v * 0.4), 0.104, k(OTTONE, 0.6))
	CastelloStile.piano(o, med.map(func(v): return v * 0.24), 0.11, NERO)
	for i in roundi(z * 2.0 / 0.16):      # la frangia
		for s in [-1.0, 1.0]:
			InterniStile._q(o, s * w - 0.1, -z + i * 0.16 + 0.03, s * w + 0.1, -z + i * 0.16 + 0.1, 0.048, k(LINO, 0.6))
	o.mat = 0


static func _guardaroba_gotico(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 1.15, -0.06), Vector3(1.86, 2.3, 0.72), EBANO)
	b(o, Vector3(0, 0.1, 0), Vector3(1.96, 0.2, 0.88), k(EBANO, 1.5))
	b(o, Vector3(0, 2.3, -0.02), Vector3(2.0, 0.14, 0.88), k(EBANO, 1.9))
	for s in [-1.0, 1.0]:
		la(o, Vector3(s * 0.45, 0.3, 0.31), arco(0.72, 1.75), 0.05, k(EBANO, 1.7))
		la(o, Vector3(s * 0.45, 0.38, 0.34), arco(0.54, 1.5), 0.04, k(EBANO, 0.8))
		pl(o, Vector3(s * 0.08, 1.15, 0.38), Vector3(0.05, 0.05, 0.05), OTTONE, 6, 4)
		guglia(o, Vector3(s * 0.9, 2.36, 0.26), 0.5, 0.08, k(EBANO, 2.0))
		guglia(o, Vector3(s * 0.9, 2.36, -0.34), 0.5, 0.08, k(EBANO, 2.0))
	la(o, Vector3(0, 2.36, 0.1), arco(1.1, 0.95), 0.1, k(EBANO, 1.6), Vector3(-25, 0, 0))
	la(o, Vector3(0.03, 0.3, 0.352), [Vector2(-0.035, 0), Vector2(0.035, 0), Vector2(0.03, 1.5), Vector2(-0.01, 1.5)], 0.03, NERO)      # non chiude mai del tutto


# ------------------------------------------------------------------ sala da pranzo e cucina
static func _tavola_festa(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var tov := Color(0.17, 0.15, 0.14)
	b(o, Vector3(0, 0.76, 0), Vector3(6.6, 0.1, 1.5), EBANO)
	b(o, Vector3(0, 0.83, 0), Vector3(6.7, 0.03, 1.6), tov)
	b(o, Vector3(0, 0.85, 0), Vector3(6.7, 0.02, 0.46), k(SANGUE, 0.8))
	for s in [-1.0, 1.0]:
		for i in 14:      # la tovaglia cade a pieghe
			o.shard(Vector3(-3.1 + i * 0.477, 0.84, s * 0.8), Vector3(-3.1 + i * 0.477, 0.25 + 0.1 * r.randf(), s * 0.84), 0.24, 0.03, k(tov, 0.75 + 0.25 * (i % 2)), 0.15, 0.0, 0.0)
		for i in 6:
			var x := -2.75 + i * 1.1
			ci(o, Vector3(x, 0.845, s * 0.52), 0.2, 0.22, 0.025, NERO, 12)
			ci(o, Vector3(x, 0.865, s * 0.52), 0.15, 0.16, 0.02, k(PORCELLANA, 0.75), 12)
			pl(o, Vector3(x, 0.9, s * 0.52), Vector3(0.09, 0.05, 0.08), Color(0.13, 0.09, 0.05).lerp(Color(0.12, 0.15, 0.09), r.randf()), 6, 4)
			b(o, Vector3(x + 0.28, 0.85, s * 0.52), Vector3(0.025, 0.015, 0.26), k(PIOMBO, 1.8))
			ci(o, Vector3(x + 0.2, 0.845, s * 0.27), 0.05, 0.06, 0.16, Color(0.22, 0.02, 0.03), 7)
	ci(o, Vector3(0, 0.85, 0), 0.5, 0.52, 0.04, k(PIOMBO, 1.7), 16)
	for e in [[0.44, 0.24, 0.89], [0.33, 0.2, 1.13], [0.21, 0.17, 1.33]]:      # la torta di nove anni fa: grigia, coi festoni caduti
		ci(o, Vector3(0, e[2], 0), e[0], float(e[0]) * 0.97, e[1], Color(0.45, 0.4, 0.38), 16)
		for i in 9:
			var a := TAU * i / 9.0
			pl(o, Vector3(cos(a) * float(e[0]), float(e[2]) + float(e[1]) - 0.03, sin(a) * float(e[0])), Vector3(0.06, 0.05, 0.06), Color(0.3, 0.08, 0.1), 6, 4)
	for i in 9:
		var a := TAU * i / 9.0
		cero(o, Vector3(cos(a) * 0.14, 1.5, sin(a) * 0.14), 0.11)
	for s in [-1.0, 1.0]:
		var x: float = s * 1.65
		ci(o, Vector3(x, 0.86, 0), 0.16, 0.04, 0.5, k(OTTONE, 0.85), 8)
		for q in 5:
			var a := TAU * q / 5.0
			var p := Vector3(x + cos(a) * 0.24, 1.42, sin(a) * 0.2)
			o.tubo([Vector3(x, 1.3, 0), Vector3(x + cos(a) * 0.16, 1.24, sin(a) * 0.13), p], [0.025, 0.022, 0.03], 5, OTTONE, 0.0)
			cero(o, p, 0.2, q != 2)
		ci(o, Vector3(s * 2.75, 0.86, 0), 0.11, 0.15, 0.2, MARMO_NERO, 9)      # fiori secchi, neri
		for q in 7:
			var a := TAU * q / 7.0
			pl(o, Vector3(s * 2.75 + cos(a) * 0.17, 1.16 + 0.06 * (q % 2), sin(a) * 0.15), Vector3(0.08, 0.07, 0.08), k(SANGUE, 0.5 + 0.5 * r.randf()), 6, 4)
	luce(Vector3(-1.7, 2.1, 0.2))
	luce(Vector3(1.7, 2.1, 0.2))


## una campana di vetro: si vede la costola chiara e cio' che c'e' dentro
static func campana(o: W3DBuilder, p: Vector3, r: float, h: float) -> void:
	ci(o, p, r * 1.15, r * 1.15, 0.05, EBANO, 12)
	for i in 6:
		var a := TAU * i / 6.0
		var q := Vector3(cos(a), 0, sin(a)) * r
		o.tubo([p + q + Vector3(0, 0.04, 0), p + q + Vector3(0, h * 0.6, 0), p + q * 0.55 + Vector3(0, h * 0.92, 0), p + Vector3(0, h, 0)], [0.012, 0.012, 0.012, 0.014], 3, VETRO, 0.0)
	pl(o, p + Vector3(0, h + 0.03, 0), Vector3(0.035, 0.035, 0.035), k(VETRO, 1.4), 6, 4)


static func _buffet_campane(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.5, -0.04), Vector3(2.8, 1.0, 0.74), EBANO)
	b(o, Vector3(0, 1.02, 0), Vector3(2.92, 0.08, 0.86), MARMO_NERO)
	for i in 4:
		la(o, Vector3(-1.02 + i * 0.68, 0.14, 0.34), arco(0.56, 0.76), 0.05, k(EBANO, 1.7))
	campana(o, Vector3(-0.92, 1.06, 0), 0.26, 0.62)      # un corvo impagliato
	pl(o, Vector3(-0.92, 1.27, 0.0), Vector3(0.1, 0.09, 0.17), Color(0.045, 0.045, 0.065), 7, 5)
	pl(o, Vector3(-0.92, 1.4, 0.13), Vector3(0.065, 0.065, 0.07), Color(0.055, 0.055, 0.075), 7, 5)
	o.shard(Vector3(-0.92, 1.39, 0.17), Vector3(-0.92, 1.36, 0.3), 0.025, 0.025, k(OTTONE, 0.7), 0.2, 0.0, 0.0)
	campana(o, Vector3(0, 1.06, 0), 0.3, 0.7)            # una mano di cera
	ci(o, Vector3(0, 1.1, 0), 0.07, 0.055, 0.2, LINO, 8)
	b(o, Vector3(0, 1.38, 0.0), Vector3(0.13, 0.18, 0.06), PORCELLANA)
	for i in 4:
		asta(o, Vector3(-0.05 + i * 0.033, 1.45, 0), Vector3(-0.07 + i * 0.046, 1.62, 0.04), 0.016, PORCELLANA)
	campana(o, Vector3(0.92, 1.06, 0), 0.26, 0.56)       # un ratto col gilet
	pl(o, Vector3(0.92, 1.2, 0), Vector3(0.1, 0.14, 0.1), Color(0.2, 0.15, 0.12), 7, 5)
	pl(o, Vector3(0.92, 1.37, 0.05), Vector3(0.065, 0.06, 0.1), Color(0.24, 0.19, 0.15), 7, 5)
	b(o, Vector3(0.92, 1.2, 0.07), Vector3(0.15, 0.17, 0.08), SANGUE)
	for x in [-1.32, 1.32, -0.46, 0.46]:
		cero(o, Vector3(x, 1.06, 0.2), 0.22, absf(x) > 1.0)
	luce(Vector3(0, 1.8, 0.7))


static func _trofei(o: W3DBuilder, r: RandomNumberGenerator) -> void:      # teste al muro: due cervi, e in mezzo uno scudo vuoto con la targa pronta
	var v := r.randi() % 2
	for i in 3:
		var x := (i - 1) * 0.95
		var y := 2.05 + 0.12 * absf(i - 1.0)
		la(o, Vector3(x, y, 0.07), [Vector2(0, -0.4), Vector2(0.27, -0.1), Vector2(0.24, 0.3), Vector2(0, 0.4), Vector2(-0.24, 0.3), Vector2(-0.27, -0.1)], 0.08, k(EBANO, 1.8), Vector3(-10, 0, 0))
		if i == 1:
			b(o, Vector3(x, y - 0.18, 0.14), Vector3(0.24, 0.07, 0.03), OTTONE)
			continue
		var c := Color(0.19, 0.12, 0.08) if v == 0 else Color(0.12, 0.1, 0.09)
		o.tubo([Vector3(x, y - 0.1, 0.1), Vector3(x, y + 0.05, 0.34), Vector3(x, y + 0.12, 0.46)], [0.17, 0.13, 0.12], 7, c)
		o.tubo([Vector3(x, y + 0.15, 0.44), Vector3(x, y + 0.06, 0.78)], [0.12, 0.06], 7, k(c, 1.2))
		pl(o, Vector3(x, y + 0.05, 0.8), Vector3(0.05, 0.045, 0.04), NERO, 6, 4)
		for s in [-1.0, 1.0]:
			pl(o, Vector3(x + s * 0.1, y + 0.19, 0.55), Vector3(0.03, 0.03, 0.03), Color(0.85, 0.75, 0.5, 0.7), 6, 4)
			o.shard(Vector3(x + s * 0.1, y + 0.2, 0.42), Vector3(x + s * 0.3, y + 0.24, 0.42), 0.05, 0.03, c, 0.4, 0.0, 0.0)
			var a := Vector3(x + s * 0.06, y + 0.24, 0.42)
			var m := a + Vector3(s * 0.2, 0.2, 0.05)
			var e := m + Vector3(s * 0.08, 0.2, 0.26)
			o.tubo([a, m, e], [0.035, 0.028, 0.012], 5, k(LINO, 0.85))
			for q in 3:
				var z := a.lerp(m, 0.6) if q == 0 else m.lerp(e, 0.4 * q - 0.2)
				asta(o, z, z + Vector3(s * (0.12 - 0.05 * q), 0.1, 0.14), 0.016, k(LINO, 0.85))


static func _cucina_ghisa(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.46, -0.02), Vector3(2.8, 0.92, 0.8), Color(0.07, 0.07, 0.08))
	b(o, Vector3(0, 0.95, 0), Vector3(2.92, 0.08, 0.92), k(FERRO, 1.5))
	b(o, Vector3(0, 0.86, 0.48), Vector3(2.8, 0.03, 0.04), k(OTTONE, 1.1))
	for i in 3:
		la(o, Vector3(-0.92 + i * 0.92, 0.14, 0.39), arco(0.7, 0.68), 0.05, k(FERRO, 1.8))
	for i in 5:      # la bocca accesa
		b(o, Vector3(-0.16 + i * 0.08, 0.36, 0.43), Vector3(0.045, 0.28, 0.02), Color(0.95, 0.32, 0.07, 0.3))
	for i in 4:
		var x := -1.0 + i * 0.66
		ci(o, Vector3(x, 0.99, 0.02), 0.27, 0.27, 0.02, k(FERRO, 2.3), 14)
		ci(o, Vector3(x, 1.0, 0.02), 0.18, 0.18, 0.02, Color(0.6, 0.13, 0.04, 0.6) if i == 1 else NERO, 12)
	ci(o, Vector3(-0.34, 1.01, 0.02), 0.29, 0.31, 0.42, Color(0.34, 0.16, 0.08), 14)      # il pentolone: qualcosa affiora
	ci(o, Vector3(-0.34, 1.36, 0.02), 0.27, 0.27, 0.03, Color(0.16, 0.05, 0.04), 14)
	for i in 4:
		asta(o, Vector3(-0.42 + i * 0.05, 1.36, 0.06), Vector3(-0.44 + i * 0.06, 1.48, 0.13), 0.02, PORCELLANA)
	ci(o, Vector3(0.98, 1.01, 0.05), 0.2, 0.23, 0.2, Color(0.4, 0.19, 0.09), 12)
	ci(o, Vector3(0.98, 1.2, 0.05), 0.2, 0.2, 0.02, Color(0.09, 0.06, 0.04), 12)
	o.tubo([Vector3(1.18, 1.16, 0.1), Vector3(1.5, 1.18, 0.24)], [0.03, 0.025], 5, FERRO)
	ci(o, Vector3(0.32, 1.0, -0.26), 0.15, 0.14, 2.0, Color(0.09, 0.09, 0.1), 10)
	b(o, Vector3(0, 2.1, -0.34), Vector3(2.7, 0.06, 0.06), OTTONE)
	for i in 6:
		if i != 3:
			var y := 1.75
			asta(o, Vector3(-1.2 + i * 0.44, 2.1, -0.3), Vector3(-1.2 + i * 0.44, y, -0.2), 0.015, FERRO)
			ci(o, Vector3(-1.2 + i * 0.44, y - 0.1, -0.16), 0.13 + 0.04 * r.randf(), 0.16, 0.08, Color(0.42, 0.2, 0.09), 10, Vector3(62, 0, 0))
	luce(Vector3(0, 0.9, 1.2))


static func _banco_macellaio(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	for x in [-0.75, 0.75]:
		for z in [-0.28, 0.28]:
			b(o, Vector3(x, 0.35, z), Vector3(0.16, 0.7, 0.16), k(MOGANO, 0.9))
	b(o, Vector3(0, 0.82, 0), Vector3(1.86, 0.26, 0.86), Color(0.33, 0.22, 0.14))
	b(o, Vector3(0.05, 0.955, 0.02), Vector3(1.1, 0.02, 0.6), Color(0.16, 0.035, 0.03))
	o.tubo([Vector3(-0.35, 1.04, -0.05), Vector3(0.0, 1.07, 0.05), Vector3(0.3, 1.03, 0.0)], [0.13, 0.17, 0.09], 8, Color(0.36, 0.1, 0.09))
	ci(o, Vector3(0.36, 1.03, 0.0), 0.05, 0.05, 0.12, k(PORCELLANA, 0.9), 6, Vector3(0, 0, -90))
	b(o, Vector3(0.62, 1.05, 0.12), Vector3(0.26, 0.2, 0.02), k(PIOMBO, 2.0), Vector3(20, 0, -24))      # la mannaia piantata
	o.tubo([Vector3(0.74, 1.1, 0.12), Vector3(0.88, 1.24, 0.14)], [0.03, 0.03], 5, EBANO)
	for i in 4:      # le dita del garzone
		o.tubo([Vector3(-0.7 + i * 0.07, 0.98, 0.24), Vector3(-0.72 + i * 0.075, 1.0, 0.36)], [0.024, 0.02], 5, PORCELLANA)


static func _campanelli_servitu(o: W3DBuilder, _r: RandomNumberGenerator) -> void:      # uno per stanza, su una molla
	b(o, Vector3(0, 2.3, 0.1), Vector3(3.0, 0.4, 0.08), k(EBANO, 1.7), Vector3(-14, 0, 0))
	for i in 8:
		var x := -1.3 + i * 0.37
		b(o, Vector3(x, 2.4, 0.16), Vector3(0.24, 0.07, 0.02), LINO, Vector3(-14, 0, 0))
		o.tubo([Vector3(x, 2.3, 0.14), Vector3(x + 0.05, 2.36, 0.3), Vector3(x, 2.24, 0.4)], [0.016, 0.016, 0.016], 4, k(FERRO, 2.0))
		ci(o, Vector3(x, 2.08, 0.42), 0.09, 0.03, 0.15, k(OTTONE, 1.2), 9)


static func _ganci_carne(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 2.3, 0), Vector3(1.9, 0.08, 0.08), k(FERRO, 1.5))
	for s in [-1.0, 1.0]:
		b(o, Vector3(s * 0.9, 1.15, 0), Vector3(0.09, 2.3, 0.09), FERRO)
	b(o, Vector3(0, 0.03, 0.05), Vector3(1.6, 0.04, 0.7), Color(0.1, 0.02, 0.02))
	for i in 3:
		var x := -0.55 + i * 0.55
		asta(o, Vector3(x, 2.3, 0), Vector3(x, 1.95, 0.02), 0.02, k(FERRO, 2.0))
		if i == 1:      # uno e' avvolto nel lenzuolo, e ha i piedi
			o.tubo([Vector3(x, 1.95, 0.02), Vector3(x, 1.4, 0.05), Vector3(x, 0.75, 0.03), Vector3(x, 0.4, 0.03)], [0.1, 0.24, 0.2, 0.1], 9, k(LINO, 0.95))
			for q in [-0.05, 0.05]:
				pl(o, Vector3(x + q, 0.33, 0.1), Vector3(0.045, 0.05, 0.1), PORCELLANA, 6, 4)
		else:
			o.tubo([Vector3(x, 1.95, 0.02), Vector3(x, 1.5, 0.05), Vector3(x, 0.95, 0.03), Vector3(x, 0.6, 0.0)], [0.06, 0.2, 0.17, 0.04], 8, Color(0.3, 0.07, 0.06))
			for q in 4:
				b(o, Vector3(x, 1.5 - q * 0.14, 0.2), Vector3(0.26, 0.035, 0.05), k(LINO, 1.1), Vector3(0, 0, r.randf_range(-6, 6)))


static func _acquaio(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.4, 0), Vector3(1.8, 0.8, 0.8), k(MARMO, 0.55))
	b(o, Vector3(0, 0.86, 0), Vector3(1.92, 0.12, 0.92), k(MARMO, 0.95))
	b(o, Vector3(-0.35, 0.925, 0.03), Vector3(0.95, 0.02, 0.62), Color(0.07, 0.02, 0.025))
	o.tubo([Vector3(-0.35, 0.95, -0.36), Vector3(-0.35, 1.35, -0.34), Vector3(-0.35, 1.36, -0.1), Vector3(-0.35, 1.2, -0.04)], [0.04, 0.04, 0.035, 0.035], 6, OTTONE, 0.0)
	b(o, Vector3(0.55, 1.0, 0.0), Vector3(0.5, 0.16, 0.5), k(EBANO, 1.6))
	for i in 5:
		ci(o, Vector3(0.38 + i * 0.085, 1.05, 0.0), 0.17, 0.17, 0.025, k(PORCELLANA, 0.85), 10, Vector3(0, 0, 80))


# ------------------------------------------------------------------ biblioteca, musica, galleria
static func _libreria(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 1.2, -0.3), Vector3(1.94, 2.4, 0.12), k(EBANO, 0.6))
	for x in [-0.94, 0.0, 0.94]:
		b(o, Vector3(x, 1.2, -0.02), Vector3(0.09, 2.4, 0.66), k(EBANO, 1.3))
		guglia(o, Vector3(x, 2.42, 0.2), 0.62, 0.07, k(EBANO, 2.1))
	b(o, Vector3(0, 2.42, -0.04), Vector3(2.0, 0.09, 0.76), k(EBANO, 1.8))
	for s in [-1.0, 1.0]:
		la(o, Vector3(s * 0.47, 2.42, 0.18), arco(0.8, 0.5), 0.06, k(EBANO, 1.6), Vector3(-30, 0, 0))
	var tinte := [Color(0.2, 0.05, 0.045), Color(0.07, 0.1, 0.14), Color(0.08, 0.12, 0.08), Color(0.2, 0.15, 0.08), Color(0.11, 0.09, 0.09)]
	for y in 5:
		b(o, Vector3(0, 0.08 + y * 0.47, -0.02), Vector3(1.86, 0.05, 0.62), k(EBANO, 1.2))
		var x := -0.87
		while x < 0.82:
			var w := r.randf_range(0.055, 0.12)
			var h := r.randf_range(0.26, 0.38)
			if r.randf() > 0.12 and absf(x + w * 0.5) > 0.07:
				var c := k(tinte[r.randi() % 5], r.randf_range(0.8, 1.5))
				b(o, Vector3(x + w * 0.5, 0.11 + y * 0.47 + h * 0.5, 0.08 + r.randf_range(-0.05, 0.06)), Vector3(w * 0.9, h, 0.36), c, Vector3(0, 0, r.randf_range(-3, 3)))
				if r.randf() < 0.3:
					b(o, Vector3(x + w * 0.5, 0.11 + y * 0.47 + h * 0.75, 0.29), Vector3(w * 0.92, 0.03, 0.02), k(OTTONE, 0.9))
			x += w
	for i in 3:      # libri e carte lasciati in cima
		b(o, Vector3(r.randf_range(-0.75, 0.75), 2.5 + i * 0.02, -0.14), Vector3(0.36, 0.08, 0.26), tinte[r.randi() % 5], Vector3(0, r.randf_range(-40, 40), 0))


static func _scala_chiocciola(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	ci(o, Vector3.ZERO, 0.09, 0.08, 2.95, k(FERRO, 1.4), 8)
	var pr := Vector3.ZERO
	for i in 14:
		var a := i * 0.42
		var y := 0.12 + i * 0.2
		o.lastra(Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, y, 0)), [Vector2(0.06, -0.05), Vector2(0.94, -0.22), Vector2(0.94, 0.22), Vector2(0.06, 0.05)], 0.05, k(FERRO, 1.2 + 0.1 * i))
		var p := Vector3(cos(a) * 0.9, y, sin(a) * 0.9)
		asta(o, p, p + Vector3(0, 0.6, 0), 0.02, k(FERRO, 1.8))
		if i > 0:
			asta(o, pr, p + Vector3(0, 0.6, 0), 0.035, k(OTTONE, 0.9))
		pr = p + Vector3(0, 0.6, 0)
	guglia(o, Vector3(0, 2.95, 0), 0.3, 0.07, OTTONE)


static func _mappamondo(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	for i in 3:
		var a := TAU * i / 3.0
		o.tubo([Vector3(cos(a) * 0.36, 0, sin(a) * 0.36), Vector3(cos(a) * 0.16, 0.3, sin(a) * 0.16), Vector3(cos(a) * 0.38, 0.72, sin(a) * 0.38)], [0.035, 0.04, 0.035], 5, EBANO)
	for i in 20:
		var a := TAU * i / 20.0
		var c := TAU * (i + 1) / 20.0
		asta(o, Vector3(cos(a) * 0.45, 0.8, sin(a) * 0.45), Vector3(cos(c) * 0.45, 0.8, sin(c) * 0.45), 0.04, k(OTTONE, 0.85))
	pl(o, Vector3(0, 0.84, 0), Vector3(0.37, 0.37, 0.37), Color(0.07, 0.085, 0.1), 14, 9)
	for e in [[0.4, 0.9, 0.17], [2.0, 0.7, 0.13], [3.6, 1.0, 0.15], [5.0, 0.6, 0.1]]:      # terre che non esistono
		var n := Vector3(cos(e[0]) * cos(e[1]), sin(e[1]), sin(e[0]) * cos(e[1]))
		pl(o, Vector3(0, 0.84, 0) + n * 0.31, Vector3(e[2], 0.09, e[2]), Color(0.27, 0.2, 0.12), 8, 4)


static func _scrittoio_barone(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	for s in [-1.0, 1.0]:
		b(o, Vector3(s * 0.66, 0.38, 0), Vector3(0.46, 0.76, 0.76), EBANO)
		for q in 3:
			b(o, Vector3(s * 0.66, 0.16 + q * 0.23, 0.39), Vector3(0.38, 0.18, 0.03), k(EBANO, 1.8))
			pl(o, Vector3(s * 0.66, 0.16 + q * 0.23, 0.42), Vector3(0.03, 0.03, 0.03), OTTONE, 5, 3)
	b(o, Vector3(0, 0.8, 0), Vector3(1.92, 0.1, 0.92), k(EBANO, 1.7))
	b(o, Vector3(0, 0.856, 0.02), Vector3(1.4, 0.015, 0.66), Color(0.05, 0.11, 0.07))
	for i in 5:
		b(o, Vector3(r.randf_range(-0.5, 0.4), 0.87 + i * 0.008, r.randf_range(-0.12, 0.2)), Vector3(0.22, 0.008, 0.3), k(LINO, r.randf_range(0.8, 1.15)), Vector3(0, r.randf_range(-40, 40), 0))
	pl(o, Vector3(0.72, 0.97, 0.12), Vector3(0.12, 0.13, 0.14), k(LINO, 1.1), 8, 5)      # il teschio fermacarte
	for x in [-0.045, 0.045]:
		pl(o, Vector3(0.72 + x, 1.0, 0.24), Vector3(0.032, 0.036, 0.03), NERO, 5, 3)
	ci(o, Vector3(-0.72, 0.85, -0.18), 0.12, 0.1, 0.05, OTTONE, 10)      # la lampada verde
	ci(o, Vector3(-0.72, 0.88, -0.18), 0.025, 0.025, 0.36, OTTONE, 6)
	b(o, Vector3(-0.72, 1.28, -0.14), Vector3(0.5, 0.1, 0.24), Color(0.1, 0.5, 0.2, 0.5))
	ci(o, Vector3(0.36, 0.86, -0.3), 0.06, 0.05, 0.1, NERO, 7)
	asta(o, Vector3(0.36, 0.92, -0.3), Vector3(0.46, 1.22, -0.36), 0.02, LINO)
	luce(Vector3(-0.72, 1.7, 0.2))


static func _bacheca_farfalle(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	for x in [-0.82, 0.82]:
		for z in [-0.3, 0.3]:
			ci(o, Vector3(x, 0, z), 0.035, 0.05, 0.8, EBANO, 6)
	b(o, Vector3(0, 0.86, 0), Vector3(1.9, 0.16, 0.88), k(EBANO, 1.7))
	b(o, Vector3(0, 0.945, 0), Vector3(1.72, 0.02, 0.7), k(LINO, 0.8))
	for i in 5:
		for q in 2:
			var p := Vector3(-0.66 + i * 0.33, 0.98, -0.17 + q * 0.34)
			var c: Color = [Color(0.2, 0.14, 0.09), Color(0.11, 0.1, 0.13), Color(0.27, 0.19, 0.09), Color(0.2, 0.05, 0.05)][r.randi() % 4]
			asta(o, p + Vector3(0, 0, -0.08), p + Vector3(0, 0, 0.08), 0.016, NERO)
			for s in [-1.0, 1.0]:
				o.lastra(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), p), [Vector2(0, -0.03), Vector2(s * 0.14, -0.13), Vector2(s * 0.13, 0.0), Vector2(s * 0.08, 0.11), Vector2(0, 0.04)], 0.012, c)
				pl(o, p + Vector3(s * 0.085, 0.012, -0.05), Vector3(0.024, 0.01, 0.024), k(LINO, 1.2), 5, 3)


static func _spinetta(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.5, -0.18), Vector3(1.86, 1.0, 0.56), EBANO)
	b(o, Vector3(0, 0.76, 0.24), Vector3(1.66, 0.12, 0.36), k(EBANO, 1.8))
	for i in 14:
		b(o, Vector3(-0.7 + i * 0.108, 0.84, 0.28), Vector3(0.095, 0.04, 0.24), k(PORCELLANA, 0.95) if i != 9 else NERO)      # un tasto manca
		if i % 7 not in [2, 6]:
			b(o, Vector3(-0.646 + i * 0.108, 0.875, 0.22), Vector3(0.05, 0.04, 0.14), NERO)
	b(o, Vector3(0, 1.08, -0.16), Vector3(1.96, 0.1, 0.66), k(EBANO, 2.0))
	for i in 11:      # le canne: dall'alto una fila di gole aperte
		var q := absf(i - 5.0)
		var h := 1.35 - q * 0.15
		var p := Vector3(-0.8 + i * 0.16, 1.12, -0.24 + 0.03 * q)
		ci(o, p, 0.05, 0.075, h, k(PIOMBO, 1.5 + 0.1 * (i % 2)), 9)
		ci(o, p + Vector3(0, h, 0), 0.05, 0.05, 0.01, NERO, 8)
		b(o, p + Vector3(0, 0.25, 0.07), Vector3(0.07, 0.07, 0.02), NERO)
	b(o, Vector3(0, 1.26, 0.08), Vector3(0.5, 0.32, 0.03), k(LINO, 1.1), Vector3(-28, 0, 0))
	for s in [-1.0, 1.0]:
		la(o, Vector3(s * 0.94, 0.0, 0.0), arco(0.5, 1.9), 0.06, k(EBANO, 1.6), Vector3(0, 90, 0))
		o.tubo([Vector3(s * 0.8, 1.1, 0.1), Vector3(s * 0.84, 1.16, 0.3)], [0.025, 0.03], 5, OTTONE)
		cero(o, Vector3(s * 0.84, 1.16, 0.3), 0.22)
	luce(Vector3(0, 1.8, 0.7))


static func _arpa(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	pl(o, Vector3(0, 0.12, 0), Vector3(0.3, 0.14, 0.3), k(OTTONE, 0.7), 8, 4)
	o.tubo([Vector3(0.36, 0.15, 0), Vector3(0.36, 1.3, 0), Vector3(0.36, 2.3, 0)], [0.06, 0.05, 0.07], 7, k(OTTONE, 1.0))
	o.tubo([Vector3(0.36, 2.3, 0), Vector3(0.05, 2.05, 0), Vector3(-0.2, 2.2, 0), Vector3(-0.45, 1.9, 0)], [0.08, 0.07, 0.07, 0.08], 7, k(OTTONE, 1.15))
	o.tubo([Vector3(-0.45, 1.9, 0), Vector3(-0.1, 0.9, 0), Vector3(0.28, 0.15, 0)], [0.08, 0.13, 0.17], 7, k(EBANO, 1.6))
	pl(o, Vector3(0.36, 2.42, 0), Vector3(0.09, 0.12, 0.11), PORCELLANA, 8, 5)      # la testina in cima non ha la faccia
	for i in 8:
		var t := 0.12 + i * 0.1
		var su := Vector3(0.36, 2.25, 0).lerp(Vector3(-0.42, 1.95, 0), t)
		var giu := Vector3(0.28, 0.2, 0).lerp(Vector3(-0.42, 1.8, 0), t)
		if i in [2, 5]:      # spezzate: si arricciano
			o.tubo([su, su + Vector3(0.03, -0.4, 0.1), su + Vector3(-0.08, -0.55, 0.22), su + Vector3(-0.02, -0.42, 0.3)], [0.01, 0.01, 0.01, 0.008], 3, k(LINO, 1.2))
		else:
			asta(o, su, giu, 0.009, k(LINO, 1.2))


static func _grammofono(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.4, 0), Vector3(0.7, 0.8, 0.7), EBANO)
	b(o, Vector3(0, 0.88, 0), Vector3(0.66, 0.18, 0.66), k(MOGANO, 1.4))
	ci(o, Vector3(0.02, 0.97, 0.06), 0.27, 0.27, 0.03, NERO, 18)
	ci(o, Vector3(0.02, 1.0, 0.06), 0.09, 0.09, 0.01, SANGUE, 12)
	o.tubo([Vector3(-0.26, 1.0, -0.26), Vector3(-0.2, 1.24, -0.26), Vector3(0.0, 1.3, -0.14)], [0.04, 0.045, 0.06], 7, OTTONE, 0.0)
	var t := Transform3D(Basis.from_euler(Vector3(0.95, 0.35, 0)), Vector3(0.0, 1.3, -0.14))      # la tromba, a petali
	for i in 10:
		var a := TAU * i / 10.0
		var c := TAU * (i + 1) / 10.0
		var f0 := t * Vector3(cos(a) * 0.06, 0, sin(a) * 0.06)
		var f1 := t * Vector3(cos(c) * 0.06, 0, sin(c) * 0.06)
		var g0 := t * Vector3(cos(a) * 0.44, 0.5, sin(a) * 0.44)
		var g1 := t * Vector3(cos(c) * 0.44, 0.5, sin(c) * 0.44)
		o.quad(f0, f1, g1, g0, k(OTTONE, 1.35 if i % 2 == 0 else 0.7))
	pl(o, t * Vector3(0, 0.06, 0), Vector3(0.08, 0.08, 0.08), NERO, 7, 4)
	o.tubo([Vector3(0.36, 0.86, 0), Vector3(0.44, 0.86, 0), Vector3(0.44, 0.72, 0.04)], [0.018, 0.018, 0.03], 5, FERRO)


## seduta (si posa su una sedia: la seduta e' a 0.54) oppure a terra
static func _bambola(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var v := r.randi() % 4
	var abito: Color = [Color(0.27, 0.05, 0.075), Color(0.09, 0.13, 0.2), Color(0.36, 0.33, 0.28), Color(0.06, 0.055, 0.075)][v]
	var cap: Color = [Color(0.09, 0.05, 0.04), Color(0.36, 0.25, 0.12), Color(0.2, 0.08, 0.04), Color(0.05, 0.045, 0.05)][v]
	telo(o, Vector3(0, 0, 0.05), 0.33, 0.35, 0.24, abito, 0.35, 8)
	pl(o, Vector3(0, 0.32, 0), Vector3(0.12, 0.17, 0.1), k(abito, 1.3), 8, 5)
	for s in [-1.0, 1.0]:
		o.tubo([Vector3(s * 0.12, 0.42, 0), Vector3(s * 0.2, 0.28, 0.08), Vector3(s * 0.14, 0.2, 0.22)], [0.05, 0.04, 0.03], 5, k(abito, 1.1))
		pl(o, Vector3(s * 0.14, 0.2, 0.25), Vector3(0.035, 0.03, 0.045), PORCELLANA, 6, 4)
		o.tubo([Vector3(s * 0.09, 0.1, 0.3), Vector3(s * 0.1, 0.02, 0.46)], [0.045, 0.04], 6, k(LINO, 1.1))
		pl(o, Vector3(s * 0.1, 0.0, 0.5), Vector3(0.045, 0.05, 0.07), NERO, 6, 4)
	volto(o, Vector3(0, 0.62, 0.02), 0.17, cap)
	if v == 2:      # a questa manca mezza faccia
		pl(o, Vector3(0.08, 0.68, 0.13), Vector3(0.09, 0.1, 0.07), NERO, 7, 4)
	pl(o, Vector3(0, 0.82, -0.05), Vector3(0.15, 0.05, 0.06), k(abito, 1.6), 6, 4)


static func _ritratto(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var v := int((r.seed - hash("ritratto") % 100000) / 101) % 5
	var g := Vector3(-40, 0, 0)      # sporge dal muro col piede in fuori: dall'alto si deve riconoscere chi e'
	var t := Transform3D(Basis.from_euler(g * PI / 180.0).scaled_local(Vector3.ONE * 0.86), Vector3(0, 0.95, 0.98))
	var pz := func(p: Vector3, s: Vector3, c: Color, gz := 0.0) -> void: o.box(t * Transform3D(Basis(Vector3.BACK, deg_to_rad(gz)), p), s, c, 0.03)
	var ov := func(p: Vector3, s: Vector3, c: Color) -> void: pl(o, t * p, s, c, 9, 5)
	o.lastra(t, arco(1.6, 2.15), 0.12, k(EBANO, 1.8))
	o.lastra(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.08, 0.05)), arco(1.4, 1.95), 0.08, OTTONE)
	o.lastra(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 0.09)), arco(1.22, 1.76), 0.06, [Color(0.05, 0.09, 0.115), Color(0.11, 0.07, 0.045), Color(0.09, 0.09, 0.08), Color(0.12, 0.045, 0.03), Color(0.05, 0.07, 0.055)][v])
	for s in [-1.0, 1.0]:
		guglia(o, t * Vector3(s * 0.8, 1.05, 0), 0.5, 0.06, k(EBANO, 2.0))
	var abito: Color = [Color(0.07, 0.15, 0.21), Color(0.22, 0.13, 0.06), Color(0.5, 0.47, 0.42), Color(0.15, 0.03, 0.035), Color(0.055, 0.06, 0.075)][v]
	ov.call(Vector3(0, 0.48, 0.13), Vector3(0.42, 0.36, 0.06), abito)
	ov.call(Vector3(0, 0.99, 0.15), Vector3(0.17, 0.22, 0.09), [Color(0.4, 0.5, 0.52), PORCELLANA, k(PORCELLANA, 1.1), PORCELLANA, PORCELLANA][v])
	for x in [-0.065, 0.065]:      # niente iridi: buchi
		ov.call(Vector3(x, 1.03, 0.235), Vector3(0.04, 0.035, 0.02), NERO)
	pz.call(Vector3(0, 0.89, 0.235), Vector3(0.09, 0.018, 0.02), Color(0.2, 0.05, 0.05))
	match v:
		0:      # l'annegato: l'acqua gli arriva al collo
			ov.call(Vector3(0, 1.14, 0.12), Vector3(0.19, 0.1, 0.08), Color(0.04, 0.06, 0.06))
			pz.call(Vector3(0, 0.46, 0.21), Vector3(1.1, 0.6, 0.02), Color(0.07, 0.2, 0.25))
			for i in 4:
				pz.call(Vector3(0.06 * (i % 2), 0.72 - i * 0.14, 0.225), Vector3(0.95 - i * 0.12, 0.025, 0.02), Color(0.28, 0.42, 0.46))
		1:      # quello col cane
			ov.call(Vector3(0, 1.17, 0.13), Vector3(0.18, 0.08, 0.08), k(EBANO, 0.8))
			ov.call(Vector3(0.3, 0.45, 0.2), Vector3(0.18, 0.2, 0.06), Color(0.09, 0.06, 0.05))
			ov.call(Vector3(0.32, 0.72, 0.22), Vector3(0.11, 0.12, 0.06), Color(0.12, 0.08, 0.06))
			for x in [-0.09, 0.09]:
				pz.call(Vector3(0.32 + x, 0.83, 0.22), Vector3(0.05, 0.13, 0.03), Color(0.07, 0.05, 0.04), x * 120.0)
				ov.call(Vector3(0.32 + x * 0.45, 0.74, 0.28), Vector3(0.02, 0.02, 0.01), Color(0.9, 0.75, 0.35, 0.6))
		2:      # la sposa: il velo scende fino in fondo
			ov.call(Vector3(0, 1.1, 0.1), Vector3(0.3, 0.26, 0.05), Color(0.55, 0.53, 0.5))
			for s in [-1.0, 1.0]:
				pz.call(Vector3(s * 0.31, 0.68, 0.15), Vector3(0.14, 0.95, 0.03), Color(0.55, 0.53, 0.5), s * 9.0)
			for i in 5:
				ov.call(Vector3(-0.12 + i * 0.06, 0.4 + 0.03 * (i % 2), 0.2), Vector3(0.05, 0.05, 0.03), Color(0.3, 0.06, 0.08))
		3:      # il bruciato: meta' tela e' carbone, coi bordi ancora accesi
			var bru: Array = [Vector2(0.02, 0.0), Vector2(0.58, 0.0), Vector2(0.58, 1.15), Vector2(0.3, 1.5), Vector2(0.12, 1.2), Vector2(0.18, 0.9), Vector2(0.0, 0.6), Vector2(0.1, 0.3)]
			o.lastra(t * Transform3D(Basis.IDENTITY, Vector3(-0.03, 0.15, 0.225)), bru, 0.02, Color(0.75, 0.2, 0.04, 0.45))
			o.lastra(t * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.15, 0.24)), bru, 0.02, NERO)
		4:      # Ansaldo: la clessidra per il collo
			ov.call(Vector3(0, 1.16, 0.13), Vector3(0.18, 0.09, 0.08), Color(0.2, 0.2, 0.21))
			ov.call(Vector3(0, 0.82, 0.2), Vector3(0.13, 0.08, 0.05), Color(0.2, 0.2, 0.21))
			for s in [-1.0, 1.0]:
				ov.call(Vector3(-0.27, 0.52 + s * 0.11, 0.21), Vector3(0.09, 0.1, 0.04), Color(0.55, 0.45, 0.25))
				pz.call(Vector3(-0.27, 0.52 + s * 0.22, 0.21), Vector3(0.22, 0.03, 0.05), OTTONE)
	pz.call(Vector3(0, -0.02, 0.1), Vector3(0.5, 0.11, 0.04), k(OTTONE, 0.9))
	if v != 4:      # il crespo nero dei morti; il barone non ce l'ha
		for s in [-1.0, 1.0]:
			o.tubo([t * Vector3(0, 2.1, 0.12), t * Vector3(s * 0.5, 1.72, 0.2), t * Vector3(s * 0.82, 1.2, 0.16), t * Vector3(s * 0.86, 0.35, 0.14)], [0.07, 0.1, 0.08, 0.05], 6, k(SETA, 1.6))
		ov.call(Vector3(0, 2.05, 0.18), Vector3(0.18, 0.11, 0.08), k(SETA, 2.0))


static func _corona_capelli(o: W3DBuilder, _r: RandomNumberGenerator) -> void:      # i capelli dei morti intrecciati a fiori
	ci(o, Vector3.ZERO, 0.36, 0.3, 0.1, EBANO, 10)
	ci(o, Vector3(0, 0.1, 0), 0.1, 0.1, 0.72, k(EBANO, 1.5), 8)
	ci(o, Vector3(0, 0.82, 0), 0.4, 0.42, 0.07, k(EBANO, 1.9), 14)
	campana(o, Vector3(0, 0.88, 0), 0.34, 0.66)
	for i in 16:
		var a := TAU * i / 16.0
		var c: Color = [Color(0.3, 0.2, 0.1), Color(0.12, 0.07, 0.05), Color(0.36, 0.3, 0.2), Color(0.22, 0.09, 0.05)][i % 4]
		pl(o, Vector3(cos(a) * 0.21, 1.12 + 0.03 * (i % 2), sin(a) * 0.21), Vector3(0.055, 0.06, 0.055), c, 6, 4)
	pl(o, Vector3(0, 1.08, 0), Vector3(0.08, 0.03, 0.1), k(PORCELLANA, 0.8), 8, 4)


# ------------------------------------------------------------------ cappella e governante
static func _altare_gotico(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.08, 0.02), Vector3(2.96, 0.16, 0.96), MARMO_NERO)
	b(o, Vector3(0, 0.6, 0.02), Vector3(2.5, 0.9, 0.72), k(MARMO, 0.55))
	for i in 5:
		la(o, Vector3(-0.96 + i * 0.48, 0.2, 0.39), arco(0.36, 0.76), 0.04, k(MARMO, 0.9))
	b(o, Vector3(0, 1.08, 0.04), Vector3(2.7, 0.1, 0.86), MARMO_NERO)
	b(o, Vector3(0, 1.14, 0.1), Vector3(1.5, 0.02, 0.74), k(SETA, 1.5))
	for e in [[0.0, 0.9, 1.75], [-0.86, 0.66, 1.25], [0.86, 0.66, 1.25]]:
		la(o, Vector3(e[0], 1.12, -0.28), arco(e[1], e[2]), 0.14, k(EBANO, 1.8), Vector3(-10, 0, 0))
		la(o, Vector3(e[0], 1.2, -0.2), arco(float(e[1]) - 0.2, float(e[2]) - 0.25), 0.06, k(OTTONE, 0.75), Vector3(-10, 0, 0))
		telo(o, Vector3(e[0], 1.24, -0.16), 0.15, 0.08, 0.5, [Color(0.1, 0.12, 0.26), Color(0.25, 0.05, 0.06)][int(absf(e[0]) > 0.1)], 0.4, 5)
		pl(o, Vector3(e[0], 1.84, -0.18), Vector3(0.09, 0.11, 0.07), NERO, 7, 5)      # i santi hanno il volto raschiato
	for x in [-1.24, -0.44, 0.44, 1.24]:
		guglia(o, Vector3(x, 2.15, -0.34), 0.75, 0.07, k(EBANO, 2.1))
	for i in 6:
		var x := -1.15 + i * 0.46
		ci(o, Vector3(x, 1.13, 0.14), 0.07, 0.04, 0.12, OTTONE, 7)
		cero(o, Vector3(x, 1.25, 0.14), 0.2 + 0.1 * (i % 3), i != 4)
	luce(Vector3(0, 2.0, 0.9))


static func _banco_gotico(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.42, 0.04), Vector3(2.7, 0.07, 0.4), k(EBANO, 1.5))
	b(o, Vector3(0, 0.78, -0.22), Vector3(2.7, 0.72, 0.07), EBANO, Vector3(-8, 0, 0))
	b(o, Vector3(0, 1.16, -0.28), Vector3(2.74, 0.07, 0.14), k(EBANO, 2.0))
	b(o, Vector3(0, 0.16, 0.36), Vector3(2.5, 0.1, 0.18), k(SANGUE, 0.8))
	for s in [-1.0, 1.0]:
		la(o, Vector3(s * 1.4, 0, 0), arco(0.86, 1.35), 0.09, k(EBANO, 1.8), Vector3(0, 90, 0))
		guglia(o, Vector3(s * 1.4, 1.32, 0), 0.3, 0.06, k(EBANO, 2.2))
	b(o, Vector3(0.6, 0.48, 0.06), Vector3(0.2, 0.05, 0.27), NERO, Vector3(0, 24, 0))
	b(o, Vector3(0.6, 0.51, 0.06), Vector3(0.03, 0.01, 0.16), OTTONE, Vector3(0, 24, 0))


static func _candeliere_alto(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		o.tubo([Vector3(cos(a) * 0.32, 0, sin(a) * 0.32), Vector3(cos(a) * 0.14, 0.16, sin(a) * 0.14), Vector3(0, 0.3, 0)], [0.035, 0.03, 0.04], 5, FERRO)
	asta(o, Vector3(0, 0.2, 0), Vector3(0, 1.5, 0), 0.045, k(FERRO, 1.5))
	for i in 7:
		var a := TAU * i / 6.0
		var p := Vector3(cos(a) * 0.3, 1.45, sin(a) * 0.3) if i < 6 else Vector3(0, 1.66, 0)
		if i < 6:
			o.tubo([Vector3(0, 1.3, 0), Vector3(cos(a) * 0.2, 1.24, sin(a) * 0.2), p], [0.025, 0.022, 0.028], 5, k(FERRO, 1.5), 0.0)
		ci(o, p, 0.04, 0.09, 0.05, OTTONE, 7)
		cero(o, p + Vector3(0, 0.05, 0), 0.16 + 0.04 * (i % 3), i != 2)
	luce(Vector3(0, 1.95, 0.2))


static func _confessionale_nero(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 1.1, -0.1), Vector3(1.9, 2.2, 0.72), EBANO)
	b(o, Vector3(0, 2.24, -0.04), Vector3(2.0, 0.1, 0.9), k(EBANO, 1.9))
	for i in 3:
		var x := (i - 1) * 0.62
		la(o, Vector3(x, 0.16, 0.28), arco(0.54, 1.9), 0.05, k(EBANO, 1.7))
		la(o, Vector3(x, 0.2, 0.32), arco(0.4, 1.7), 0.04, k(SANGUE, 0.7) if i != 1 else NERO)
		if i != 1:
			for q in 3:
				o.tubo([Vector3(x - 0.13 + q * 0.13, 1.7, 0.36), Vector3(x - 0.13 + q * 0.13, 0.25, 0.4)], [0.05, 0.075], 5, k(SANGUE, 0.8 + 0.4 * (q % 2)))
		la(o, Vector3(x, 2.28, 0.12), arco(0.56, 0.6), 0.08, k(EBANO, 1.5), Vector3(-28, 0, 0))
	for x in [-0.95, -0.31, 0.31, 0.95]:
		guglia(o, Vector3(x, 2.28, 0.3), 0.55, 0.06, k(EBANO, 2.1))
	for s in [-1.0, 1.0]:      # da dentro, quattro dita sulla tenda
		for q in 2:
			o.tubo([Vector3(-0.62 + s * 0.05, 1.12 + q * 0.05, 0.4), Vector3(-0.62 + s * 0.05, 1.1 + q * 0.05, 0.47)], [0.02, 0.018], 4, PORCELLANA)


static func _madonna_velata(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.2, 0), Vector3(0.84, 0.4, 0.84), MARMO_NERO)
	telo(o, Vector3(0, 0.4, 0), 0.4, 0.36, 1.05, k(MARMO, 1.05), 0.42, 9)
	for s in [-1.0, 1.0]:
		o.tubo([Vector3(s * 0.2, 1.4, 0.04), Vector3(s * 0.27, 1.12, 0.2), Vector3(s * 0.04, 1.2, 0.34)], [0.09, 0.08, 0.045], 6, k(MARMO, 1.15))
	pl(o, Vector3(0, 1.66, 0.08), Vector3(0.14, 0.18, 0.15), k(MARMO, 1.3), 8, 6)
	telo(o, Vector3(0, 1.0, 0.02), 0.44, 0.42, 0.86, Color(0.3, 0.3, 0.34), 0.26, 10)
	pl(o, Vector3(0, 1.86, 0.02), Vector3(0.2, 0.1, 0.2), Color(0.38, 0.38, 0.42), 9, 5)


static func _letto_governante(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	for z in [-0.92, 0.92]:
		var h := 1.15 if z < 0.0 else 0.78
		for x in [-0.42, 0.42]:
			ci(o, Vector3(x, 0, z), 0.04, 0.04, h, k(OTTONE, 0.85), 6)
			pl(o, Vector3(x, h + 0.05, z), Vector3(0.07, 0.07, 0.07), k(OTTONE, 1.2), 7, 5)
		b(o, Vector3(0, h - 0.1, z), Vector3(0.84, 0.04, 0.04), OTTONE)
		for i in 4:
			asta(o, Vector3(-0.25 + i * 0.17, 0.35, z), Vector3(-0.25 + i * 0.17, h - 0.1, z), 0.018, OTTONE)
	b(o, Vector3(0, 0.42, 0), Vector3(0.84, 0.24, 1.78), LINO)
	pl(o, Vector3(0, 0.6, -0.64), Vector3(0.32, 0.1, 0.19), k(LINO, 1.4), 8, 5)
	var tt := [Color(0.27, 0.1, 0.09), Color(0.12, 0.17, 0.2), Color(0.32, 0.26, 0.15), Color(0.16, 0.12, 0.18)]      # la trapunta: l'unica cosa allegra del castello
	for i in 4:
		for q in 6:
			b(o, Vector3(-0.32 + i * 0.213, 0.57 + 0.012 * ((i + q) % 2), -0.3 + q * 0.22), Vector3(0.21, 0.05, 0.215), k(tt[(i * 3 + q * 5) % 4], 1.25))


static func _macchina_cucire(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	for s in [-1.0, 1.0]:
		la(o, Vector3(s * 0.62, 0, 0), arco(0.6, 0.75), 0.04, FERRO, Vector3(0, 90, 0))
	b(o, Vector3(0, 0.18, 0.06), Vector3(0.5, 0.04, 0.3), k(FERRO, 1.8))
	b(o, Vector3(0, 0.78, 0), Vector3(1.6, 0.08, 0.64), k(MOGANO, 1.4))
	b(o, Vector3(0.1, 0.86, -0.08), Vector3(0.72, 0.08, 0.24), NERO)
	o.tubo([Vector3(0.38, 0.88, -0.08), Vector3(0.38, 1.18, -0.08), Vector3(0.1, 1.24, -0.08), Vector3(-0.16, 1.18, -0.08), Vector3(-0.18, 0.95, -0.08)], [0.09, 0.075, 0.07, 0.07, 0.04], 7, Color(0.04, 0.04, 0.05), 0.0)
	ci(o, Vector3(0.44, 1.14, -0.08), 0.14, 0.14, 0.05, k(OTTONE, 1.1), 14, Vector3(0, 0, -90))
	o.lattice(Vector3(-0.72, 0.84, -0.24), Vector3(0.0, 0.92, -0.2), Vector3(-0.8, 0.83, 0.32), Vector3(-0.1, 0.84, 0.42), 5, 4, k(SETA, 1.7), 0.35, 0.03, Vector3.UP)      # un vestitino nero, da finire
	ci(o, Vector3(0.62, 0.83, 0.16), 0.05, 0.05, 0.1, k(SANGUE, 1.6), 7)


static func _gabbia_canarino(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	for i in 3:
		var a := TAU * i / 3.0
		asta(o, Vector3(0, 0.3, 0), Vector3(cos(a) * 0.3, 0, sin(a) * 0.3), 0.035, EBANO)
	asta(o, Vector3(0, 0.2, 0), Vector3(0, 1.0, 0), 0.04, k(EBANO, 1.5))
	ci(o, Vector3(0, 1.0, 0), 0.32, 0.32, 0.05, OTTONE, 14)
	for i in 10:
		var a := TAU * i / 10.0
		var q := Vector3(cos(a), 0, sin(a)) * 0.3
		o.tubo([q + Vector3(0, 1.04, 0), q + Vector3(0, 1.5, 0), q * 0.6 + Vector3(0, 1.74, 0), Vector3(0, 1.84, 0)], [0.012, 0.012, 0.012, 0.014], 3, k(OTTONE, 1.2), 0.0)
	pl(o, Vector3(0, 1.9, 0), Vector3(0.05, 0.06, 0.05), OTTONE, 6, 4)
	pl(o, Vector3(0.08, 1.1, 0.06), Vector3(0.06, 0.05, 0.1), Color(0.55, 0.42, 0.08), 7, 4)      # sul fondo, zampe in su
	for x in [-0.02, 0.02]:
		asta(o, Vector3(0.08 + x, 1.13, 0.08), Vector3(0.08 + x, 1.2, 0.1), 0.008, k(OTTONE, 0.7))


static func _stufa_malora(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		o.tubo([Vector3(cos(a) * 0.36, 0, sin(a) * 0.36), Vector3(cos(a) * 0.26, 0.2, sin(a) * 0.26)], [0.05, 0.05], 5, FERRO)
	ci(o, Vector3(0, 0.18, 0), 0.34, 0.38, 0.1, k(FERRO, 1.6), 12)
	ci(o, Vector3(0, 0.28, 0), 0.32, 0.27, 0.62, Color(0.07, 0.07, 0.08), 12)
	ci(o, Vector3(0, 0.9, 0), 0.34, 0.3, 0.07, k(FERRO, 1.8), 12)
	for i in 6:      # le feritoie accese, tutt'attorno e in cima
		var a := TAU * i / 6.0 + 0.26
		b(o, Vector3(cos(a) * 0.3, 0.55, sin(a) * 0.3), Vector3(0.07, 0.3, 0.07), Color(1.0, 0.42, 0.12, 0.3))
	ci(o, Vector3(0, 0.965, 0), 0.17, 0.17, 0.02, Color(1.0, 0.36, 0.1, 0.3), 12)
	ci(o, Vector3(0.14, 0.98, 0.06), 0.13, 0.1, 0.17, Color(0.3, 0.32, 0.36), 10)      # il bollitore del te'
	o.tubo([Vector3(0.24, 1.04, 0.1), Vector3(0.34, 1.14, 0.14)], [0.03, 0.02], 5, Color(0.3, 0.32, 0.36))
	luce(Vector3(0, 1.4, 0.3))


# ------------------------------------------------------------------ le camere
static func _letto_baldacchino(o: W3DBuilder, _r: RandomNumberGenerator) -> void:      # sembra un catafalco
	b(o, Vector3(0, 0.32, 0), Vector3(1.86, 0.5, 2.8), EBANO)
	b(o, Vector3(0, 0.62, 0.02), Vector3(1.7, 0.16, 2.6), LINO)
	b(o, Vector3(0, 0.73, 0.42), Vector3(1.82, 0.08, 1.84), k(SANGUE, 0.85))
	for i in 3:
		for q in 4:
			pl(o, Vector3(-0.56 + i * 0.56, 0.77, -0.25 + q * 0.44), Vector3(0.24, 0.05, 0.2), k(SANGUE, 1.1), 6, 4)
	for s in [-1.0, 1.0]:
		pl(o, Vector3(s * 0.42, 0.8, -1.0), Vector3(0.34, 0.12, 0.24), k(LINO, 1.3), 8, 5)
		for z in [-1.32, 1.32]:
			ci(o, Vector3(s * 0.86, 0, z), 0.09, 0.07, 2.35, k(EBANO, 1.6), 8)
			guglia(o, Vector3(s * 0.86, 2.35, z), 0.65, 0.1, k(EBANO, 2.1))
			for q in 3:      # tende di crespo raccolte ai pali
				o.tubo([Vector3(s * 0.9, 2.3, z - signf(z) * 0.12 * q), Vector3(s * 0.94, 1.2, z - signf(z) * 0.07 * q), Vector3(s * 0.93, 0.05, z - signf(z) * 0.15 * q)], [0.07, 0.06, 0.1], 5, k(SETA, 1.0 + 0.6 * (q % 2)))
		b(o, Vector3(s * 0.86, 2.3, 0), Vector3(0.12, 0.14, 2.6), k(EBANO, 1.8))
		for i in 7:
			o.shard(Vector3(s * 0.88, 2.28, -1.08 + i * 0.36), Vector3(s * 0.9, 1.95, -1.08 + i * 0.36), 0.16, 0.03, k(SETA, 1.6), 0.1, 0.0, 0.0)
	b(o, Vector3(0, 2.3, 1.32), Vector3(1.7, 0.14, 0.12), k(EBANO, 1.8))
	la(o, Vector3(0, 0.6, -1.33), arco(1.7, 2.0), 0.1, k(EBANO, 1.4))
	la(o, Vector3(0, 0.8, -1.27), arco(1.2, 1.5), 0.06, k(SANGUE, 0.6))
	o.tubo([Vector3(0.34, 0.86, 0.3), Vector3(0.4, 0.88, -0.3), Vector3(0.42, 0.9, -0.72)], [0.12, 0.17, 0.12], 8, k(LINO, 0.9))      # un lato solo e' stato dormito


static func _toeletta(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	for x in [-0.78, 0.78]:
		ci(o, Vector3(x, 0, 0.26), 0.035, 0.05, 0.72, EBANO, 6)
	b(o, Vector3(0, 0.6, -0.04), Vector3(1.76, 0.26, 0.7), EBANO)
	b(o, Vector3(0, 0.77, 0), Vector3(1.9, 0.07, 0.84), k(MARMO, 0.7))
	la(o, Vector3(0, 0.8, -0.26), arco(0.96, 1.5), 0.08, k(OTTONE, 0.9), Vector3(-10, 0, 0))
	for i in 5:
		o.tubo([Vector3(-0.44 + i * 0.22, 2.0 + 0.24 * (1.0 - absf(i - 2.0) * 0.5), -0.36), Vector3(-0.46 + i * 0.23, 1.35, -0.12), Vector3(-0.48 + i * 0.24, 0.84, 0.02 + 0.07 * (i % 2))], [0.08, 0.11, 0.1], 5, k(SETA, 1.1 + 0.7 * (i % 2)))
	for i in 6:
		var p := Vector3(r.randf_range(-0.8, 0.8), 0.81, r.randf_range(0.12, 0.32))
		ci(o, p, 0.04, 0.03, r.randf_range(0.09, 0.2), [k(OTTONE, 1.1), Color(0.16, 0.06, 0.18), Color(0.12, 0.2, 0.2)][i % 3], 7)
	b(o, Vector3(0.55, 0.83, 0.16), Vector3(0.1, 0.04, 0.3), k(PIOMBO, 1.9), Vector3(0, 30, 0))      # la spazzola, ancora coi capelli
	for i in 4:
		o.tubo([Vector3(0.55, 0.86, 0.12 + i * 0.03), Vector3(0.68, 0.84, 0.24 + i * 0.03), Vector3(0.62, 0.7, 0.46)], [0.008, 0.008, 0.006], 3, Color(0.34, 0.24, 0.12))


static func _baule_viaggio(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.32, 0), Vector3(1.6, 0.64, 0.78), Color(0.15, 0.085, 0.05))
	o.tubo([Vector3(-0.8, 0.64, 0), Vector3(0.8, 0.64, 0)], [0.38, 0.38], 10, Color(0.17, 0.095, 0.055), 0.0, true, 0.0)
	for x in [-0.6, 0.0, 0.6]:
		o.tubo([Vector3(x - 0.05, 0.64, 0), Vector3(x + 0.05, 0.64, 0)], [0.4, 0.4], 10, k(EBANO, 1.8), 0.0, true, 0.0)
		b(o, Vector3(x, 0.32, 0.4), Vector3(0.1, 0.64, 0.03), k(EBANO, 1.8))
	for x in [-0.3, 0.3]:
		b(o, Vector3(x, 0.62, 0.41), Vector3(0.14, 0.18, 0.05), OTTONE)
	asta(o, Vector3(-0.85, 0.5, 0.42), Vector3(0.85, 0.56, 0.42), 0.03, k(FERRO, 1.8))      # e una catena attorno


static func _letto_velo(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	var bianco := Color(0.46, 0.43, 0.42)
	b(o, Vector3(0, 0.3, 0.05), Vector3(1.3, 0.2, 1.75), k(bianco, 0.9))
	b(o, Vector3(0, 0.45, 0.05), Vector3(1.2, 0.14, 1.66), k(bianco, 1.15))
	for z in [-0.84, 0.94]:
		for x in [-0.62, 0.62]:
			ci(o, Vector3(x, 0, z), 0.04, 0.04, 0.95, bianco, 6)
			pl(o, Vector3(x, 1.0, z), Vector3(0.06, 0.06, 0.06), OTTONE, 6, 4)
		la(o, Vector3(0, 0.4, z), arco(1.1, 0.95), 0.05, k(bianco, 0.8))
	pl(o, Vector3(0, 0.58, -0.56), Vector3(0.38, 0.1, 0.2), k(bianco, 1.35), 8, 5)
	b(o, Vector3(0, 0.54, 0.35), Vector3(1.24, 0.06, 1.0), Color(0.3, 0.16, 0.19))      # rifatto: nessuno ci ha piu' dormito
	b(o, Vector3(0, 0.56, -0.18), Vector3(1.24, 0.06, 0.18), k(bianco, 1.3))
	ci(o, Vector3(0, 2.5, -0.6), 0.32, 0.3, 0.06, OTTONE, 14)      # il velo appeso alla corona
	for i in 12:
		var a := TAU * i / 12.0
		var fuori := Vector3(cos(a) * 0.95, 0.04, -0.15 + sin(a) * 0.92)
		if sin(a) > 0.6:
			continue
		o.tubo([Vector3(cos(a) * 0.28, 2.5, -0.6 + sin(a) * 0.26), fuori.lerp(Vector3(0, 2.5, -0.5), 0.42), fuori], [0.03, 0.05, 0.07], 4, Color(0.34, 0.33, 0.37))
	pl(o, Vector3(0.0, 0.62, -0.28), Vector3(0.07, 0.06, 0.13), Color(0.16, 0.09, 0.05), 6, 4)      # un orsetto


static func _casa_bambole(o: W3DBuilder, _r: RandomNumberGenerator) -> void:      # e' Castel Malora, visto da fuori; nella torre c'e' una luce
	var m := Color(0.25, 0.23, 0.26)
	b(o, Vector3(0, 0.2, 0), Vector3(1.86, 0.4, 0.84), k(MOGANO, 1.2))
	b(o, Vector3(0, 0.75, -0.06), Vector3(1.4, 0.7, 0.56), m)
	for i in 5:
		for q in 2:
			la(o, Vector3(-0.5 + i * 0.25, 0.46 + q * 0.32, 0.23), arco(0.13, 0.24), 0.03, NERO if (i + q * 2) % 4 != 1 else Color(0.8, 0.5, 0.18, 0.5))
	for s in [-1.0, 1.0]:
		ci(o, Vector3(s * 0.72, 0.4, 0.08), 0.18, 0.17, 0.95, k(m, 0.9), 9)
		ci(o, Vector3(s * 0.72, 1.35, 0.08), 0.23, 0.0, 0.5, Color(0.09, 0.09, 0.14), 9)
	b(o, Vector3(0, 1.1, -0.18), Vector3(1.44, 0.05, 0.62), Color(0.09, 0.09, 0.14), Vector3(28, 0, 0))
	b(o, Vector3(0, 1.1, 0.1), Vector3(1.44, 0.05, 0.62), Color(0.12, 0.12, 0.17), Vector3(-28, 0, 0))
	b(o, Vector3(0.12, 1.3, -0.12), Vector3(0.3, 0.8, 0.3), k(m, 1.1))
	ci(o, Vector3(0.12, 1.62, 0.04), 0.1, 0.1, 0.03, Color(0.9, 0.75, 0.42, 0.4), 12, Vector3(70, 0, 0))
	ci(o, Vector3(0.12, 1.7, -0.12), 0.24, 0.0, 0.6, Color(0.09, 0.09, 0.14), 4, Vector3(0, 45, 0))
	for i in 3:      # e gli abitanti, in fila fuori dalla porta
		telo(o, Vector3(-0.2 + i * 0.2, 0.4, 0.32), 0.05, 0.05, 0.12, [SANGUE, SETA, k(LINO, 1.2)][i], 0.4, 4)
		pl(o, Vector3(-0.2 + i * 0.2, 0.56, 0.32), Vector3(0.035, 0.04, 0.035), PORCELLANA, 6, 4)


static func _cavallo_dondolo(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	var c := Color(0.36, 0.33, 0.31)
	for s in [-1.0, 1.0]:
		o.tubo([Vector3(-0.66, 0.26, s * 0.22), Vector3(-0.28, 0.06, s * 0.22), Vector3(0.28, 0.06, s * 0.22), Vector3(0.66, 0.26, s * 0.22)], [0.045, 0.055, 0.055, 0.045], 5, k(SANGUE, 1.5))
		for x in [-0.3, 0.3]:
			asta(o, Vector3(x * 1.25, 0.1, s * 0.22), Vector3(x, 0.62, s * 0.12), 0.055, c)
	pl(o, Vector3(0, 0.72, 0), Vector3(0.44, 0.2, 0.19), c, 10, 6)
	o.tubo([Vector3(0.3, 0.76, 0), Vector3(0.45, 1.05, 0), Vector3(0.5, 1.2, 0)], [0.16, 0.12, 0.1], 7, c)
	o.tubo([Vector3(0.46, 1.22, 0), Vector3(0.8, 1.06, 0)], [0.12, 0.07], 7, k(c, 1.1))
	for i in 6:
		pl(o, Vector3(0.24 + i * 0.05, 0.95 + i * 0.07, 0), Vector3(0.09, 0.08, 0.05), Color(0.06, 0.05, 0.05), 6, 4)
	o.tubo([Vector3(-0.42, 0.78, 0), Vector3(-0.6, 0.72, 0), Vector3(-0.68, 0.42, 0)], [0.06, 0.07, 0.02], 5, Color(0.06, 0.05, 0.05))
	pl(o, Vector3(-0.03, 0.9, 0), Vector3(0.2, 0.07, 0.2), SANGUE, 8, 4)
	for s in [-1.0, 1.0]:
		pl(o, Vector3(0.58, 1.22, s * 0.1), Vector3(0.045, 0.045, 0.03), NERO, 6, 4)
	for i in 5:
		b(o, Vector3(0.76 + 0.012 * i, 1.03, -0.05 + i * 0.025), Vector3(0.04, 0.06, 0.018), PORCELLANA)      # i denti


static func _carrozzina(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	for s in [-1.0, 1.0]:
		for z in [-0.3, 0.3]:
			for i in 12:
				var a := TAU * i / 12.0
				var c := TAU * (i + 1) / 12.0
				asta(o, Vector3(s * 0.3, 0.22 + sin(a) * 0.2, z + cos(a) * 0.2), Vector3(s * 0.3, 0.22 + sin(c) * 0.2, z + cos(c) * 0.2), 0.024, k(FERRO, 1.7))
	o.tubo([Vector3(0, 0.62, -0.42), Vector3(0, 0.58, 0), Vector3(0, 0.64, 0.42)], [0.2, 0.3, 0.2], 9, Color(0.05, 0.045, 0.06))
	b(o, Vector3(0, 0.82, 0.12), Vector3(0.44, 0.05, 0.6), Color(0.38, 0.35, 0.34))
	for i in 5:      # la capote a mantice
		var a := 0.1 + i * 0.32
		la(o, Vector3(0, 0.78, -0.12), [Vector2(-0.3, 0), Vector2(0.3, 0), Vector2(0.3, 0.3), Vector2(0.16, 0.44), Vector2(-0.16, 0.44), Vector2(-0.3, 0.3)], 0.07, k(SETA, 1.0 + 0.7 * (i % 2)), Vector3(-rad_to_deg(a), 0, 0))
	pl(o, Vector3(0, 0.9, 0.05), Vector3(0.1, 0.09, 0.1), NERO, 7, 5)      # dentro c'e' solo buio
	o.tubo([Vector3(0, 0.75, 0.42), Vector3(0, 1.0, 0.6)], [0.03, 0.03], 5, FERRO)
	b(o, Vector3(0, 1.0, 0.6), Vector3(0.5, 0.05, 0.05), PORCELLANA)


static func _teatrino(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.45, 0), Vector3(1.8, 0.9, 0.7), Color(0.18, 0.045, 0.055))
	b(o, Vector3(0, 0.93, 0.08), Vector3(1.9, 0.07, 0.86), k(OTTONE, 0.9))
	la(o, Vector3(0, 0.95, -0.3), arco(1.8, 1.75), 0.08, k(EBANO, 1.5), Vector3(-6, 0, 0))
	la(o, Vector3(0, 1.0, -0.24), arco(1.4, 1.4), 0.05, Color(0.04, 0.05, 0.1), Vector3(-6, 0, 0))
	for s in [-1.0, 1.0]:
		for q in 3:
			o.tubo([Vector3(s * (0.5 + q * 0.12), 2.2 - q * 0.25, -0.2), Vector3(s * (0.68 + q * 0.07), 0.98, -0.06)], [0.07, 0.09], 5, k(SANGUE, 0.8 + 0.5 * (q % 2)))
	for e in [[-0.38, SETA, 0.0], [0.05, Color(0.3, 0.28, 0.27), 14.0], [0.42, SANGUE, -20.0]]:      # maggiordomo, bambina, papa'. I fili salgono nel buio
		var x: float = e[0]
		telo(o, Vector3(x, 1.0, 0.05), 0.13, 0.11, 0.3, e[1], 0.4, 5)
		pl(o, Vector3(x, 1.42, 0.06), Vector3(0.08, 0.1, 0.09), PORCELLANA, 7, 5)
		b(o, Vector3(x, 1.43, 0.15), Vector3(0.09, 0.02, 0.02), NERO)
		for q in [-0.12, 0.12]:
			asta(o, Vector3(x + q, 1.25, 0.06), Vector3(x + q * 0.4, 2.3, -0.05), 0.007, k(LINO, 1.2))
		b(o, Vector3(x, 2.3, -0.05), Vector3(0.28, 0.03, 0.04), k(EBANO, 1.8), Vector3(0, e[2], 0))


static func _giocattoli(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	for i in 6:
		var p := Vector3(r.randf_range(-0.7, 0.7), 0.1, r.randf_range(-0.5, 0.5))
		b(o, p, Vector3(0.2, 0.2, 0.2), [Color(0.3, 0.1, 0.09), Color(0.1, 0.15, 0.22), Color(0.36, 0.3, 0.18)][i % 3], Vector3(0, r.randf() * 90.0, 0))
		b(o, p + Vector3(0, 0.105, 0), Vector3(0.1, 0.01, 0.03), LINO, Vector3(0, r.randf() * 90.0, 0))
	for i in 4:      # i soldatini fanno la guardia a qualcosa che non c'e'
		var a := TAU * i / 4.0
		ci(o, Vector3(cos(a) * 0.3, 0, sin(a) * 0.3), 0.04, 0.03, 0.18, Color(0.32, 0.05, 0.06), 6)
		pl(o, Vector3(cos(a) * 0.3, 0.22, sin(a) * 0.3), Vector3(0.03, 0.05, 0.03), NERO, 5, 4)


## la famiglia, disegnata per terra: papa', mamma, Fedele con un orologio in mano. La figura piccola e' stata cancellata
static func _disegni_gesso(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	o.mat = W3DBuilder.M_PLAIN
	var g := Color(0.5, 0.48, 0.45)
	var seg := func(a: Vector2, c: Vector2, col := g) -> void:
		var n := (c - a).orthogonal().normalized() * 0.022
		CastelloStile.piano(o, [a - n, c - n * 0.7, c + n, a + n * 1.2], 0.05, col)
	var giro := func(c: Vector2, ra: float, col := g, m := 12) -> void:
		for i in m:
			seg.call(c + Vector2.from_angle(TAU * i / m) * ra * (1.0 + 0.08 * sin(i * 2.3)), c + Vector2.from_angle(TAU * (i + 1.2) / m) * ra * (1.0 + 0.08 * sin(i * 2.3 + 2.3)), col)
	for e in [[-1.15, 1.0, false], [-0.45, 0.86, true], [1.15, 1.3, false]]:
		var x: float = e[0]
		var s: float = e[1]
		giro.call(Vector2(x, -0.62 * s), 0.17 * s)
		seg.call(Vector2(x, -0.45 * s), Vector2(x, 0.2 * s))
		seg.call(Vector2(x - 0.28 * s, -0.12 * s), Vector2(x, -0.3 * s))
		seg.call(Vector2(x + 0.28 * s, -0.12 * s), Vector2(x, -0.3 * s))
		if e[2]:
			seg.call(Vector2(x, -0.2), Vector2(x - 0.26, 0.4))
			seg.call(Vector2(x, -0.2), Vector2(x + 0.26, 0.4))
			seg.call(Vector2(x - 0.26, 0.4), Vector2(x + 0.26, 0.4))
		seg.call(Vector2(x, 0.2 * s), Vector2(x - 0.15 * s, 0.68 * s))
		seg.call(Vector2(x, 0.2 * s), Vector2(x + 0.15 * s, 0.68 * s))
	giro.call(Vector2(1.68, -0.1), 0.18)
	seg.call(Vector2(1.68, -0.1), Vector2(1.68, -0.25))
	seg.call(Vector2(1.68, -0.1), Vector2(1.66, -0.24))
	for i in 9:      # gli scarabocchi rossi sopra la bambina
		var y := -0.34 + i * 0.1
		seg.call(Vector2(0.1 + 0.05 * (i % 3), y), Vector2(0.62 - 0.04 * (i % 2), y + 0.14 * (1 if i % 2 == 0 else -1)), Color(0.42, 0.06, 0.07))
	giro.call(Vector2(0.35, -0.42), 0.13)
	seg.call(Vector2(-1.6, 0.86), Vector2(1.75, 0.9))
	o.mat = 0


static func _tavolino_te(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	ci(o, Vector3.ZERO, 0.22, 0.06, 0.12, EBANO, 8)
	ci(o, Vector3(0, 0.1, 0), 0.05, 0.05, 0.38, EBANO, 7)
	ci(o, Vector3(0, 0.46, 0), 0.44, 0.46, 0.05, k(LINO, 1.05), 16)
	pl(o, Vector3(0, 0.6, 0), Vector3(0.12, 0.11, 0.12), k(PORCELLANA, 0.9), 9, 5)
	o.tubo([Vector3(0.1, 0.58, 0), Vector3(0.22, 0.68, 0)], [0.03, 0.018], 5, PORCELLANA)
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		ci(o, Vector3(cos(a) * 0.31, 0.51, sin(a) * 0.31), 0.085, 0.09, 0.015, PORCELLANA, 9)
		ci(o, Vector3(cos(a) * 0.31, 0.525, sin(a) * 0.31), 0.035, 0.055, 0.07, PORCELLANA, 8)
		ci(o, Vector3(cos(a) * 0.31, 0.585, sin(a) * 0.31), 0.045, 0.045, 0.008, Color(0.17, 0.02, 0.02), 8)      # non e' te'


static func _letto_medico(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	for z in [-0.9, 0.9]:
		la(o, Vector3(0, 0.1, z), arco(0.88, 1.05 if z < 0.0 else 0.8), 0.05, k(FERRO, 1.7))
	b(o, Vector3(0, 0.4, 0), Vector3(0.82, 0.1, 1.76), FERRO)
	b(o, Vector3(0, 0.5, 0), Vector3(0.8, 0.14, 1.72), k(LINO, 0.85))
	pl(o, Vector3(0, 0.62, -0.62), Vector3(0.3, 0.08, 0.18), k(LINO, 1.1), 8, 5)
	pl(o, Vector3(0.04, 0.585, 0.15), Vector3(0.24, 0.02, 0.36), Color(0.17, 0.05, 0.035), 9, 4)      # la macchia ha la forma di chi c'era
	for z in [-0.25, 0.2, 0.62]:
		b(o, Vector3(0, 0.6, z), Vector3(0.88, 0.035, 0.09), Color(0.17, 0.09, 0.045))
		b(o, Vector3(0.12, 0.62, z), Vector3(0.1, 0.03, 0.12), k(OTTONE, 1.2))


static func _macchina_fotografica(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	for i in 3:
		var a := TAU * i / 3.0 + PI * 0.5
		asta(o, Vector3(0, 1.1, 0), Vector3(cos(a) * 0.42, 0, sin(a) * 0.42), 0.035, k(MOGANO, 1.4))
	b(o, Vector3(0, 1.24, -0.14), Vector3(0.52, 0.5, 0.18), k(MOGANO, 1.5))
	for i in 4:
		b(o, Vector3(0, 1.24, -0.01 + i * 0.075), Vector3(0.44 - 0.035 * i, 0.42 - 0.035 * i, 0.055), NERO if i % 2 == 0 else k(SANGUE, 0.8))
	b(o, Vector3(0, 1.24, 0.3), Vector3(0.36, 0.36, 0.06), k(MOGANO, 1.6))
	ci(o, Vector3(0, 1.24, 0.32), 0.11, 0.12, 0.14, k(OTTONE, 1.2), 12, Vector3(90, 0, 0))
	ci(o, Vector3(0, 1.24, 0.465), 0.09, 0.09, 0.01, Color(0.3, 0.36, 0.45), 12, Vector3(90, 0, 0))
	telo(o, Vector3(0, 0.72, -0.3), 0.34, 0.28, 0.8, k(SETA, 1.2), 0.62, 8)      # il panno: sembra che sotto ci sia qualcuno


static func _posa_morto(o: W3DBuilder, _r: RandomNumberGenerator) -> void:      # vestito bene, seduto, con l'asta che gli tiene su la testa
	b(o, Vector3(0, 0.28, 0), Vector3(0.7, 0.3, 0.68), k(SANGUE, 0.7))
	la(o, Vector3(0, 0.36, -0.3), arco(0.72, 1.15), 0.1, k(EBANO, 1.8), Vector3(-8, 0, 0))
	pl(o, Vector3(0, 0.84, -0.06), Vector3(0.24, 0.36, 0.18), Color(0.07, 0.065, 0.08), 9, 6)
	b(o, Vector3(0, 0.92, 0.11), Vector3(0.12, 0.26, 0.04), k(LINO, 1.2))
	for s in [-1.0, 1.0]:
		o.tubo([Vector3(s * 0.12, 0.52, 0.0), Vector3(s * 0.14, 0.54, 0.38), Vector3(s * 0.14, 0.05, 0.42)], [0.1, 0.08, 0.06], 6, Color(0.06, 0.055, 0.07))
		o.tubo([Vector3(s * 0.24, 1.04, -0.04), Vector3(s * 0.32, 0.72, 0.06), Vector3(s * 0.13, 0.62, 0.26)], [0.08, 0.07, 0.05], 6, Color(0.075, 0.07, 0.085))
		pl(o, Vector3(s * 0.12, 0.63, 0.3), Vector3(0.05, 0.035, 0.07), Color(0.5, 0.5, 0.46), 6, 4)
	pl(o, Vector3(0, 1.32, -0.02), Vector3(0.14, 0.18, 0.15), Color(0.5, 0.5, 0.45), 9, 6)
	pl(o, Vector3(0, 1.42, -0.08), Vector3(0.155, 0.12, 0.14), Color(0.08, 0.06, 0.05), 8, 5)
	for x in [-0.055, 0.055]:      # gli occhi glieli hanno dipinti sulle palpebre
		pl(o, Vector3(x, 1.35, 0.12), Vector3(0.036, 0.028, 0.02), k(LINO, 1.7), 6, 4)
		pl(o, Vector3(x, 1.35, 0.138), Vector3(0.015, 0.015, 0.012), NERO, 5, 3)
	asta(o, Vector3(0, 0, -0.4), Vector3(0, 1.36, -0.28), 0.028, k(FERRO, 2.0))
	for s in [-1.0, 1.0]:
		asta(o, Vector3(0, 1.34, -0.28), Vector3(s * 0.15, 1.32, -0.05), 0.02, k(FERRO, 2.0))


static func _armadio_medico(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 1.05, -0.22), Vector3(1.8, 2.1, 0.34), k(EBANO, 0.8))
	for s in [-1.0, 1.0]:
		b(o, Vector3(s * 0.9, 1.05, -0.05), Vector3(0.08, 2.1, 0.66), k(EBANO, 1.5))
	for y in 4:
		b(o, Vector3(0, 0.3 + y * 0.52, 0.0), Vector3(1.78, 0.05, 0.6), k(EBANO, 1.4))
		for i in 6:
			var x := -0.74 + i * 0.3
			var h := r.randf_range(0.18, 0.34)
			var c: Color = [Color(0.12, 0.2, 0.13), Color(0.22, 0.13, 0.05), Color(0.24, 0.26, 0.2), Color(0.15, 0.05, 0.06)][r.randi() % 4]
			ci(o, Vector3(x, 0.33 + y * 0.52, 0.1), 0.09, 0.09, h, c, 9)
			ci(o, Vector3(x, 0.33 + y * 0.52 + h, 0.1), 0.05, 0.06, 0.05, k(LINO, 0.8), 7)
			if y == 3 and i % 2 == 0:
				pl(o, Vector3(x, 0.36 + y * 0.52 + h, 0.12), Vector3(0.06, 0.05, 0.06), k(PORCELLANA, 0.85), 7, 4)
	la(o, Vector3(0, 2.1, -0.2), arco(1.7, 0.9 + 0.62), 0.08, k(EBANO, 1.7), Vector3(-30, 0, 0))


static func _orologi_muro(o: W3DBuilder, r: RandomNumberGenerator) -> void:      # tutti a un minuto da mezzanotte
	for e in [[-0.7, 2.25, 0.3], [0.0, 2.45, 0.22], [0.62, 2.2, 0.34], [-0.25, 1.95, 0.2], [0.18, 1.98, 0.17], [-1.05, 1.9, 0.18], [1.05, 1.9, 0.16]]:
		var p := Vector3(e[0], e[1], 0.1)
		var g := Vector3(58, 0, 0)
		var t := Basis.from_euler(g * PI / 180.0)
		ci(o, p, e[2], e[2], 0.1, [k(EBANO, 1.8), OTTONE, k(MOGANO, 1.6)][r.randi() % 3], 14, g)
		ci(o, p + t * Vector3(0, 0.1, 0), float(e[2]) * 0.82, float(e[2]) * 0.82, 0.015, k(LINO, 1.1), 14, g)
		o.box(Transform3D(t, p + t * Vector3(0, 0.125, -float(e[2]) * 0.3)), Vector3(0.028, 0.02, float(e[2]) * 0.62), NERO, 0.0)
		o.box(Transform3D(t * Basis(Vector3.UP, 0.105), p + t * Vector3(-0.03, 0.125, -float(e[2]) * 0.24)), Vector3(0.028, 0.02, float(e[2]) * 0.5), NERO, 0.0)


static func _pelle_orso(o: W3DBuilder, _r: RandomNumberGenerator) -> void:      # la testa e' ancora intera
	var c := Color(0.13, 0.08, 0.055)
	var cont: Array = [Vector2(-0.25, -0.95), Vector2(0.25, -0.95), Vector2(0.55, -0.7), Vector2(1.15, -1.05), Vector2(1.3, -0.8), Vector2(0.75, -0.3), Vector2(0.72, 0.4), Vector2(1.1, 0.95), Vector2(0.9, 1.15),
		Vector2(0.4, 0.8), Vector2(0.0, 0.95), Vector2(-0.4, 0.8), Vector2(-0.9, 1.15), Vector2(-1.1, 0.95), Vector2(-0.72, 0.4), Vector2(-0.75, -0.3), Vector2(-1.3, -0.8), Vector2(-1.15, -1.05), Vector2(-0.55, -0.7)]
	o.lastra(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.07, 0)), cont, 0.05, c)
	o.lastra(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.12, 0)), cont.map(func(q): return Vector2(q.x * 0.6, q.y * 0.72)), 0.04, k(c, 1.4))
	for s in [-1.0, 1.0]:
		for e in [Vector3(s * 1.24, 0.12, -0.94), Vector3(s * 1.02, 0.12, 1.08)]:
			for q in 3:
				o.shard(e + Vector3((q - 1) * 0.07, 0, 0), e + Vector3((q - 1) * 0.1 + s * 0.05, 0.02, 0.16 * signf(e.z)), 0.02, 0.02, LINO, 0.3, 0.0, 0.0)
	pl(o, Vector3(0, 0.26, -1.1), Vector3(0.27, 0.22, 0.28), k(c, 1.3), 9, 6)
	pl(o, Vector3(0, 0.2, -1.4), Vector3(0.15, 0.13, 0.18), k(c, 1.7), 8, 5)
	pl(o, Vector3(0, 0.27, -1.55), Vector3(0.05, 0.04, 0.04), NERO, 6, 4)
	for s in [-1.0, 1.0]:
		pl(o, Vector3(s * 0.21, 0.44, -1.0), Vector3(0.08, 0.08, 0.05), c, 6, 4)
		pl(o, Vector3(s * 0.11, 0.4, -1.32), Vector3(0.035, 0.03, 0.035), Color(0.85, 0.6, 0.2, 0.6), 6, 4)
		for q in 3:
			o.shard(Vector3(s * (0.04 + q * 0.04), 0.13, -1.54 + q * 0.05), Vector3(s * (0.05 + q * 0.05), 0.08, -1.66 + q * 0.06), 0.02, 0.02, k(LINO, 1.5), 0.2, 0.0, 0.0)


static func _cassaforte(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.6, -0.04), Vector3(0.86, 1.2, 0.76), Color(0.07, 0.08, 0.08))
	b(o, Vector3(0, 1.22, -0.04), Vector3(0.92, 0.06, 0.82), k(OTTONE, 0.7))
	b(o, Vector3(0, 0.6, 0.36), Vector3(0.7, 1.0, 0.06), k(FERRO, 1.5))
	ci(o, Vector3(0, 0.68, 0.38), 0.13, 0.12, 0.08, k(OTTONE, 1.2), 12, Vector3(90, 0, 0))
	for i in 4:
		var a := TAU * i / 4.0
		asta(o, Vector3(0, 0.68, 0.48), Vector3(cos(a) * 0.19, 0.68 + sin(a) * 0.19, 0.48), 0.018, OTTONE)
	campana(o, Vector3(0, 1.25, -0.04), 0.24, 0.5)      # sopra, la prima ciocca di Ottavia
	o.tubo([Vector3(-0.1, 1.34, -0.04), Vector3(0.0, 1.42, 0.06), Vector3(0.12, 1.34, -0.02)], [0.03, 0.045, 0.02], 6, Color(0.38, 0.27, 0.13))


# ------------------------------------------------------------------ la torre
## il quadrante e' al posto e con l'inclinazione di prima: le lancette le mette castello.gd
static func _orologio_malora(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.2, 0), Vector3(4.9, 0.4, 1.8), k(MARMO_NERO, 1.1))
	for i in 9:
		la(o, Vector3(-2.16 + i * 0.54, 0.04, 0.9), arco(0.42, 0.36), 0.05, k(MARMO_NERO, 2.2))
	b(o, Vector3(0, 0.46, -0.1), Vector3(4.5, 0.12, 1.5), k(EBANO, 1.4))
	for s in [-1.0, 1.0]:
		for q in 3:
			ci(o, Vector3(s * (1.86 + q * 0.18), 0.5, -0.42 + 0.12 * (q % 2)), 0.1, 0.08, 2.4, k(EBANO, 1.7), 8)
		b(o, Vector3(s * 2.04, 2.95, -0.36), Vector3(0.66, 0.16, 0.6), k(EBANO, 2.0))
		guglia(o, Vector3(s * 2.04, 3.0, -0.36), 0.3, 0.12, OTTONE)
		telo(o, Vector3(s * 1.62, 0.52, 0.42), 0.26, 0.24, 1.0, k(FERRO, 1.5), 0.42, 7)      # due figure incappucciate reggono il tempo
		pl(o, Vector3(s * 1.6, 1.62, 0.46), Vector3(0.16, 0.18, 0.17), k(FERRO, 1.8), 8, 5)
		pl(o, Vector3(s * 1.57, 1.62, 0.6), Vector3(0.09, 0.11, 0.05), NERO, 7, 4)
		o.tubo([Vector3(s * 1.5, 1.4, 0.5), Vector3(s * 1.26, 1.5, 0.62)], [0.09, 0.06], 6, k(FERRO, 1.6))
	la(o, Vector3(0, 1.1, -0.62), arco(3.4, 2.1 + 0.9), 0.12, k(EBANO, 1.3), Vector3(-6, 0, 0))
	var g := Vector3(62, 0, 0)
	ci(o, Vector3(0, 1.75, 0.05), 1.36, 1.36, 0.16, OTTONE, 32, g)
	ci(o, Vector3(0, 1.8, 0.13), 1.22, 1.22, 0.14, Color(0.44, 0.45, 0.45), 32, g)
	var t := Basis.from_euler(g * PI / 180.0)
	for i in 12:
		var a := TAU * i / 12.0
		var q := Vector3(0, 1.8, 0.13) + t * Vector3(sin(a) * 1.0, 0.16, -cos(a) * 1.0)
		var w := 0.05
		for z in ([-1, 0, 1] if i % 3 == 0 else [0]):
			o.box(Transform3D(t * Basis(Vector3.UP, -a), q) * Transform3D(Basis.IDENTITY, Vector3(z * 0.085, 0, 0)), Vector3(w, 0.03, 0.28), NERO, 0.0)
	for i in 24:
		var a := TAU * i / 24.0
		o.box(Transform3D(t * Basis(Vector3.UP, -a), Vector3(0, 1.8, 0.13) + t * Vector3(sin(a) * 0.7, 0.15, -cos(a) * 0.7)), Vector3(0.1, 0.015, 0.02), k(OTTONE, 0.8), 0.0)
	for e in [[-0.95, 0.85, 0.74, 0.32], [0.95, 0.85, 0.74, 0.32], [0.0, 0.62, 0.86, 0.24]]:
		CastelloStile._ruota(o, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(70)), Vector3(e[0], e[1], e[2])), e[3], 0.1, OTTONE, 12)
	asta(o, Vector3(0, 0.95, 0.8), Vector3(0.7, 0.5, 1.0), 0.04, OTTONE)      # il pendolo, fermo di traverso
	pl(o, Vector3(0.78, 0.46, 1.02), Vector3(0.22, 0.22, 0.08), k(OTTONE, 1.35), 12, 6)
	luce(Vector3(0, 2.6, 1.3))


static func _pesi_catene(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	for e in [[-0.22, 0.0, 0.9], [0.22, -0.1, 0.35], [0.0, 0.22, 1.35]]:
		var p := Vector3(e[0], e[2], e[1])
		ci(o, p, 0.15, 0.15, 0.62, k(PIOMBO, 1.2), 10)
		ci(o, p + Vector3(0, 0.62, 0), 0.15, 0.04, 0.12, OTTONE, 10)
		var y: float = float(e[2]) + 0.76
		while y < 3.0:
			b(o, Vector3(e[0], y, e[1]), Vector3(0.075, 0.11, 0.025), k(FERRO, 1.9), Vector3(0, 90.0 * (roundi(y / 0.11) % 2), 0))
			y += 0.11
	b(o, Vector3(0, 0.05, 0.03), Vector3(0.9, 0.1, 0.9), k(FERRO, 1.2))


static func _ingranaggi_torre(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var v := r.randi() % 2
	b(o, Vector3(0, 0.12, 0), Vector3(1.9, 0.24, 0.8), FERRO)
	for s in [-1.0, 1.0]:
		b(o, Vector3(s * 0.8, 0.7, -0.3), Vector3(0.14, 1.2, 0.14), k(FERRO, 1.5))
	var g := Basis(Vector3.RIGHT, deg_to_rad(38))
	CastelloStile._ruota(o, Transform3D(g, Vector3(-0.3, 0.72, -0.02)), 0.6, 0.12, k(OTTONE, 0.75), 16)
	CastelloStile._ruota(o, Transform3D(g, Vector3(0.58, 0.95, -0.2)), 0.33, 0.12, k(OTTONE, 1.05), 10)
	CastelloStile._ruota(o, Transform3D(g, Vector3(0.62, 0.5, 0.2)), 0.22, 0.1, k(FERRO, 2.2), 8)
	if v == 1:      # qualcosa ci e' rimasto preso
		o.tubo([Vector3(0.2, 0.95, 0.1), Vector3(0.24, 0.7, 0.36), Vector3(0.3, 0.3, 0.46)], [0.1, 0.09, 0.06], 6, Color(0.06, 0.055, 0.07))
		pl(o, Vector3(0.31, 0.24, 0.48), Vector3(0.05, 0.07, 0.04), Color(0.5, 0.5, 0.45), 6, 4)


# ------------------------------------------------------------------ sotto: cantina, cisterna, cripta
static func _rastrelliera_vini(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 1.1, -0.34), Vector3(1.9, 2.2, 0.1), k(EBANO, 0.6))
	for x in [-0.93, 0.93]:
		b(o, Vector3(x, 1.1, -0.04), Vector3(0.08, 2.2, 0.7), k(EBANO, 1.3))
	for y in 5:
		b(o, Vector3(0, 0.14 + y * 0.46, -0.04), Vector3(1.86, 0.05, 0.66), k(EBANO, 1.4))
		for i in 6:
			if r.randf() < 0.82:
				var c: Color = [Color(0.05, 0.1, 0.06), Color(0.12, 0.03, 0.04), Color(0.09, 0.07, 0.04)][r.randi() % 3]
				var p := Vector3(-0.74 + i * 0.295, 0.27 + y * 0.46, 0)
				o.tubo([p + Vector3(0, 0, -0.25), p + Vector3(0, 0, 0.12), p + Vector3(0, 0, 0.22), p + Vector3(0, 0, 0.42)], [0.09, 0.09, 0.035, 0.035], 7, c, 0.0)
				pl(o, p + Vector3(0, 0, 0.42), Vector3(0.05, 0.05, 0.05), k(SANGUE, 1.4), 6, 4)
	for i in 3:
		cero(o, Vector3(-0.6 + i * 0.5, 2.02, 0.1), 0.12, false)


static func _botti_vino(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	for s in [-1.0, 1.0]:
		var x: float = s * 0.48
		o.tubo([Vector3(x, 0.52, -0.42), Vector3(x, 0.52, 0.0), Vector3(x, 0.52, 0.42)], [0.36, 0.46, 0.36], 12, Color(0.17, 0.1, 0.06), 0.0, true, 0.0)
		for z in [-0.3, 0.3]:
			o.tubo([Vector3(x, 0.52, z - 0.035), Vector3(x, 0.52, z + 0.035)], [0.425, 0.425], 12, k(FERRO, 1.7), 0.0, true, 0.0)
		ci(o, Vector3(x, 0.52, 0.41), 0.3, 0.3, 0.03, Color(0.24, 0.15, 0.09), 12, Vector3(90, 0, 0))
		ci(o, Vector3(x, 0.3, 0.44), 0.035, 0.03, 0.14, OTTONE, 6, Vector3(90, 0, 0))
	pl(o, Vector3(0.48, 0.03, 0.44), Vector3(0.34, 0.02, 0.22), Color(0.13, 0.015, 0.025), 9, 3)      # gocciola: denso


static func bara(o: W3DBuilder, p: Vector3, l: float, w: float, h: float, col: Color, g := 0.0) -> void:
	var cont: Array = [Vector2(-l * 0.5, -w * 0.32), Vector2(-l * 0.22, -w * 0.5), Vector2(l * 0.5, -w * 0.28), Vector2(l * 0.5, w * 0.28), Vector2(-l * 0.22, w * 0.5), Vector2(-l * 0.5, w * 0.32)]
	var t := Transform3D(Basis(Vector3.UP, deg_to_rad(g)) * Basis(Vector3.RIGHT, PI * 0.5), p + Vector3(0, h * 0.5, 0))
	o.lastra(t, cont, h, col)
	o.lastra(t * Transform3D(Basis.IDENTITY, Vector3(0, 0, -h * 0.5 - 0.025)), cont.map(func(q): return q * 1.05), 0.05, k(col, 1.35))
	o.lastra(t * Transform3D(Basis.IDENTITY, Vector3(0, 0, -h * 0.5 - 0.06)), cont.map(func(q): return q * 0.82), 0.03, k(col, 0.9))


static func _bare_impilate(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	bara(o, Vector3(0, 0.02, -0.04), 1.9, 0.82, 0.38, k(MOGANO, 1.1))
	bara(o, Vector3(0.05, 0.5, -0.06), 1.84, 0.76, 0.36, k(EBANO, 1.7), 6.0)
	b(o, Vector3(-0.2, 1.0, -0.08), Vector3(0.52, 0.03, 0.07), OTTONE, Vector3(0, 6, 0))
	b(o, Vector3(-0.32, 1.0, -0.08), Vector3(0.07, 0.03, 0.28), OTTONE, Vector3(0, 6, 0))
	for i in 4:      # il segno di una terza, piccola, che non c'e' piu'
		b(o, Vector3(-0.45 + i * 0.3, 0.02, 0.44), Vector3(0.22, 0.02, 0.05), k(LINO, 0.8))


static func _carbone(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	pl(o, Vector3(0, 0.08, 0), Vector3(0.86, 0.42, 0.44), Color(0.035, 0.035, 0.045), 10, 5)
	for i in 16:
		var a := r.randf() * TAU
		var q := sqrt(r.randf())
		o.rock(Vector3(cos(a) * 0.8 * q, 0.1 + 0.4 * (1.0 - q), sin(a) * 0.38 * q), Vector3.ONE * r.randf_range(0.14, 0.26), Color(0.06, 0.06, 0.075) if i % 4 else Color(0.1, 0.1, 0.13), 0.1, 0.25, a)
	asta(o, Vector3(0.5, 0.35, 0.1), Vector3(0.72, 1.35, -0.3), 0.03, k(MOGANO, 1.5))
	b(o, Vector3(0.46, 0.26, 0.14), Vector3(0.28, 0.32, 0.04), k(FERRO, 1.8), Vector3(-20, 20, 0))
	for i in 3:      # e delle ossa piccole, bruciate male
		o.tubo([Vector3(-0.5 + i * 0.16, 0.42 - 0.03 * i, 0.2), Vector3(-0.42 + i * 0.16, 0.36, 0.36)], [0.03, 0.026], 5, k(LINO, 0.9))


static func _scala_cantina(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	for s in [-1.0, 1.0]:
		asta(o, Vector3(s * 0.28, 0, 0.3), Vector3(s * 0.26, 2.9, -0.34), 0.05, k(EBANO, 1.8))
	for i in 9:
		var t := 0.08 + i * 0.1
		asta(o, Vector3(-0.28, 2.9 * t, 0.3 - 0.64 * t), Vector3(0.28, 2.9 * t, 0.3 - 0.64 * t), 0.035, k(MOGANO, 1.7))


static func _colonna_gotica(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	var c := Color(0.24, 0.24, 0.27)
	ci(o, Vector3.ZERO, 0.48, 0.42, 0.2, k(c, 0.7), 8)
	ci(o, Vector3(0, 0.2, 0), 0.22, 0.22, 2.3, k(c, 0.75), 8)
	for i in 6:
		var a := TAU * i / 6.0
		ci(o, Vector3(cos(a) * 0.24, 0.2, sin(a) * 0.24), 0.09, 0.085, 2.3, c, 7)
		o.tubo([Vector3(cos(a) * 0.24, 2.45, sin(a) * 0.24), Vector3(cos(a) * 0.42, 2.75, sin(a) * 0.42), Vector3(cos(a) * 0.8, 3.0, sin(a) * 0.8)], [0.09, 0.08, 0.06], 6, k(c, 1.1), 0.0)
	ci(o, Vector3(0, 2.4, 0), 0.34, 0.46, 0.2, k(c, 1.2), 8)
	ci(o, Vector3(0, 0.5, 0), 0.36, 0.36, 0.06, k(FERRO, 1.8), 10)      # un anello di ferro, all'altezza dei polsi di un bambino


static func _vestito_galleggia(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	telo(o, Vector3(0, 0.05, 0.25), 0.55, 0.62, 0.09, Color(0.42, 0.4, 0.42), 0.4, 11)
	pl(o, Vector3(0, 0.11, -0.28), Vector3(0.17, 0.07, 0.24), Color(0.46, 0.44, 0.46), 9, 4)
	for s in [-1.0, 1.0]:
		o.tubo([Vector3(s * 0.13, 0.1, -0.38), Vector3(s * 0.4, 0.09, -0.5), Vector3(s * 0.62, 0.08, -0.36)], [0.07, 0.07, 0.05], 6, Color(0.42, 0.4, 0.42))
	b(o, Vector3(0, 0.15, -0.06), Vector3(0.36, 0.05, 0.08), k(SANGUE, 1.2))      # il nastro; dentro non c'e' nessuno


static func _angelo_piangente(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var c := Color(0.32, 0.33, 0.36)
	var v := r.randi() % 2
	b(o, Vector3(0, 0.22, 0), Vector3(0.86, 0.44, 0.8), MARMO_NERO)
	telo(o, Vector3(0, 0.44, 0.02), 0.36, 0.33, 0.95, c, 0.45, 9)
	pl(o, Vector3(0, 1.42, 0), Vector3(0.21, 0.24, 0.16), k(c, 1.1), 9, 6)
	pl(o, Vector3(0, 1.74, 0.1), Vector3(0.14, 0.16, 0.15), k(c, 1.2), 8, 6)
	pl(o, Vector3(0, 1.82, 0.04), Vector3(0.17, 0.13, 0.17), k(c, 0.75), 8, 5)
	for s in [-1.0, 1.0]:
		if v == 0 or s < 0.0:      # le mani sugli occhi
			o.tubo([Vector3(s * 0.2, 1.5, 0.02), Vector3(s * 0.26, 1.34, 0.24), Vector3(s * 0.07, 1.72, 0.27)], [0.08, 0.07, 0.05], 6, k(c, 1.25))
		else:                      # questo ne ha tolta una, e guarda
			o.tubo([Vector3(s * 0.2, 1.5, 0.02), Vector3(s * 0.32, 1.24, 0.2), Vector3(s * 0.24, 1.2, 0.46)], [0.08, 0.07, 0.045], 6, k(c, 1.25))
			pl(o, Vector3(0.06, 1.77, 0.24), Vector3(0.035, 0.03, 0.02), NERO, 6, 4)
		for q in 4:      # ali aperte: penne lunghe, che si leggono dall'alto
			var a := 0.25 + q * 0.3
			o.shard(Vector3(s * 0.12, 1.55 - q * 0.1, -0.16), Vector3(s * (0.12 + cos(a) * 0.72), 1.72 + sin(a) * 0.5 - q * 0.3, -0.3 - 0.06 * q), 0.13, 0.05, k(c, 0.95 + 0.12 * q), 0.45, 0.0, 0.0)


static func _tomba_ringhiera(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var v := r.randi() % 2
	b(o, Vector3(0, 0.12, 0), Vector3(2.7, 0.24, 1.7), k(MARMO_NERO, 1.2))
	b(o, Vector3(0, 0.42, 0), Vector3(2.1, 0.4, 1.0), k(MARMO, 0.6))
	b(o, Vector3(0, 0.66, 0), Vector3(2.24, 0.1, 1.14), k(MARMO, 0.8))
	if v == 0:      # il gisant, col crespo sul volto
		o.tubo([Vector3(-0.55, 0.85, 0), Vector3(0.0, 0.84, 0), Vector3(0.82, 0.8, 0)], [0.2, 0.19, 0.1], 9, k(MARMO, 1.0))
		pl(o, Vector3(-0.8, 0.86, 0), Vector3(0.16, 0.14, 0.14), k(MARMO, 1.1), 8, 5)
		b(o, Vector3(-0.8, 0.98, 0), Vector3(0.3, 0.04, 0.34), k(SETA, 1.5))
		b(o, Vector3(-0.2, 1.03, 0), Vector3(0.24, 0.07, 0.1), k(MARMO, 1.2))
	else:           # coperchio spostato: dentro e' buio
		b(o, Vector3(0.1, 0.72, -0.02), Vector3(1.6, 0.03, 0.66), NERO)
		bara(o, Vector3(0.25, 0.72, 0.3), 1.9, 0.72, 0.1, k(MARMO, 0.95), 14.0)
		for i in 4:
			o.tubo([Vector3(-0.72 + i * 0.06, 0.72, -0.34), Vector3(-0.73 + i * 0.065, 0.79, -0.42)], [0.022, 0.018], 4, Color(0.5, 0.5, 0.45))
	for s in [-1.0, 1.0]:
		for i in 10:
			var x := -1.35 + i * 0.3
			o.shard(Vector3(x, 0.1, s * 0.88), Vector3(x, 0.98, s * 0.88), 0.032, 0.032, k(FERRO, 1.5), 0.82, 0.0, 0.0)
		b(o, Vector3(0, 0.62, s * 0.88), Vector3(2.8, 0.035, 0.035), k(FERRO, 1.5))
		for i in 5:
			o.shard(Vector3(s * 1.4, 0.1, -0.6 + i * 0.3), Vector3(s * 1.4, 0.98, -0.6 + i * 0.3), 0.032, 0.032, k(FERRO, 1.5), 0.82, 0.0, 0.0)
		b(o, Vector3(s * 1.4, 0.62, 0), Vector3(0.035, 0.035, 1.76), k(FERRO, 1.5))


static func _bara_bimba(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var bianco := Color(0.55, 0.53, 0.52)
	b(o, Vector3(0, 0.22, 0), Vector3(1.9, 0.44, 0.92), MARMO_NERO)
	telo(o, Vector3(0, 0.02, 0), 1.02, 0.54, 0.44, k(SETA, 1.3), 0.86, 14)
	bara(o, Vector3(0, 0.48, 0), 1.5, 0.62, 0.34, bianco)
	b(o, Vector3(0.05, 0.93, 0), Vector3(0.6, 0.02, 0.05), OTTONE)
	b(o, Vector3(-0.1, 0.93, 0), Vector3(0.05, 0.02, 0.24), OTTONE)
	pl(o, Vector3(0.42, 0.96, 0.02), Vector3(0.09, 0.05, 0.09), Color(0.35, 0.1, 0.14), 7, 4)      # una rosa che non e' appassita
	for i in 14:
		var a := TAU * i / 14.0
		pl(o, Vector3(cos(a) * 0.86, 0.48, sin(a) * 0.4), Vector3(0.08, 0.07, 0.08), [k(bianco, 0.8), Color(0.24, 0.07, 0.1), Color(0.15, 0.12, 0.16)][r.randi() % 3], 6, 4)
	luce(Vector3(0, 1.6, 0.6))


## var. 0 pozza con le impronte che se ne vanno, 1 un corpo trascinato, 2 mani che si aggrappano al pavimento
static func _sangue_malora(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	o.mat = W3DBuilder.M_PLAIN
	var v := r.randi() % 3
	var c := Color(0.22, 0.012, 0.018) if not o is CastelloInciso else Color(0.088, 0.013, 0.014)      # grafica nuova: secco, bevuto dal pavimento
	var macchia := func(p: Vector2, ra: float, y := 0.055) -> void:
		var cont: Array = []
		for i in 14:
			cont.append(p + Vector2.from_angle(TAU * i / 14.0) * ra * r.randf_range(0.72, 1.2))
		CastelloStile.piano(o, cont, y, c)
	var mano := func(p: Vector2, a: float) -> void:
		var t := Transform2D(a, p)
		CastelloStile.piano(o, CastelloStile.cerchio(0.085, 8), 0.056, c, t)
		for i in 5:
			var d := Vector2.from_angle(-PI * 0.5 + (i - 2) * 0.36)
			var n := d.orthogonal() * 0.022
			CastelloStile.piano(o, [d * 0.06 - n, d * 0.22 - n * 0.7, d * 0.22 + n * 0.7, d * 0.06 + n], 0.057, c, t)
	match v:
		0:
			macchia.call(Vector2.ZERO, 0.7)
			macchia.call(Vector2(0.5, 0.3), 0.36, 0.057)
			for i in 6:
				var p := Vector2(0.95 + i * 0.36, 0.2 + (0.13 if i % 2 == 0 else -0.13))
				CastelloStile.piano(o, [p + Vector2(-0.12, -0.03), p + Vector2(0.08, -0.055), p + Vector2(0.13, 0.0), p + Vector2(0.08, 0.055), p + Vector2(-0.12, 0.03)], 0.055, c.lerp(Color(0.1, 0.06, 0.06), i / 7.0))
		1:
			macchia.call(Vector2(-1.7, 0), 0.5)
			for q in 5:
				var z := -0.26 + q * 0.13
				for i in 9:
					if r.randf() < 0.85:
						var x := -1.6 + i * 0.4
						var s := sin(x * 1.3) * 0.22
						var s2 := sin((x + 0.4) * 1.3) * 0.22
						CastelloStile.piano(o, [Vector2(x, z + s - 0.045), Vector2(x + 0.42, z + s2 - 0.03), Vector2(x + 0.42, z + s2 + 0.03), Vector2(x, z + s + 0.045)], 0.055, k(c, r.randf_range(0.8, 1.3)))
			mano.call(Vector2(1.6, -0.55), 0.9)
			mano.call(Vector2(0.9, 0.7), 2.2)
		2:
			for i in 7:
				mano.call(Vector2(r.randf_range(-0.8, 0.8), r.randf_range(-0.7, 0.7)), r.randf_range(-0.8, 0.8))
			for i in 4:      # le unghie
				CastelloStile.piano(o, [Vector2(-0.3 + i * 0.06, 0.1), Vector2(-0.28 + i * 0.06, 0.1), Vector2(-0.24 + i * 0.07, 1.1), Vector2(-0.28 + i * 0.07, 1.1)], 0.055, k(c, 1.2))
	o.mat = 0


## il barone lo scrive da allora. La mano peggiora a ogni riga
static func _scritta_dorme(o: W3DBuilder, r: RandomNumberGenerator, parola := "DORME") -> void:
	o.mat = W3DBuilder.M_PLAIN
	var rosso := Color(0.42, 0.02, 0.03) if not o is CastelloInciso else Color(0.150, 0.017, 0.019)
	var lett := {"D": [[0, 0, 0, 1], [0, 0, 0.6, 0.3], [0.6, 0.3, 0.6, 0.7], [0.6, 0.7, 0, 1]], "O": [[0.3, 0, 0.65, 0.5], [0.65, 0.5, 0.3, 1], [0.3, 1, 0, 0.5], [0, 0.5, 0.3, 0]], "R": [[0, 0, 0, 1], [0, 0, 0.55, 0.2], [0.55, 0.2, 0, 0.5], [0.1, 0.5, 0.6, 1]],
		"M": [[0, 1, 0.1, 0], [0.1, 0, 0.35, 0.6], [0.35, 0.6, 0.6, 0], [0.6, 0, 0.7, 1]], "E": [[0, 0, 0, 1], [0, 0, 0.55, 0], [0, 0.5, 0.45, 0.5], [0, 1, 0.55, 1]],
		"A": [[0, 1, 0.3, 0], [0.3, 0, 0.6, 1], [0.12, 0.62, 0.5, 0.62]], "S": [[0.55, 0.08, 0.1, 0.1], [0.1, 0.1, 0.05, 0.42], [0.05, 0.42, 0.55, 0.58], [0.55, 0.58, 0.48, 0.92], [0.48, 0.92, 0, 0.95]],
		"L": [[0, 0, 0, 1], [0, 1, 0.55, 1]], "P": [[0, 0, 0, 1], [0, 0, 0.55, 0.2], [0.55, 0.2, 0, 0.5]]}
	for riga in 3:
		var h := 0.62 - riga * 0.1
		var x := -0.3 * parola.length() + r.randf_range(-0.3, 0.3)
		for l in parola:
			for s: Array in lett[l]:
				var j := 0.05 + riga * 0.05
				var a := Vector2(x + float(s[0]) * h, -1.1 + riga * 0.85 + float(s[1]) * h) + Vector2(r.randf_range(-j, j), r.randf_range(-j, j))
				var e := Vector2(x + float(s[2]) * h, -1.1 + riga * 0.85 + float(s[3]) * h) + Vector2(r.randf_range(-j, j), r.randf_range(-j, j))
				var n := (e - a).orthogonal().normalized() * 0.05
				CastelloStile.piano(o, [a - n, e - n * 0.6, e + n * 0.8, a + n], 0.055, rosso)
				if r.randf() < 0.3:
					CastelloStile.piano(o, [e - Vector2(0.02, 0), e + Vector2(0.02, 0), e + Vector2(0.006, r.randf_range(0.12, 0.3))], 0.055, rosso)
			x += h * 0.95
	o.mat = 0


static func _fiori_secchi(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var v := r.randi() % 3
	var c: Color = [Color(0.2, 0.05, 0.07), Color(0.17, 0.14, 0.1), Color(0.12, 0.08, 0.15)][v]
	for i in 14:
		var a := TAU * i / 14.0
		pl(o, Vector3(cos(a) * 0.4, 0.08, sin(a) * 0.4), Vector3(0.1, 0.07, 0.1), k(c, r.randf_range(0.7, 1.5)), 6, 4)
		if i % 2 == 0:
			o.shard(Vector3(cos(a) * 0.4, 0.05, sin(a) * 0.4), Vector3(cos(a + 0.3) * 0.62, 0.06, sin(a + 0.3) * 0.62), 0.05, 0.02, Color(0.08, 0.09, 0.05), 0.4, 0.0, 0.0)
	for s in [-1.0, 1.0]:
		o.tubo([Vector3(0, 0.12, 0.4), Vector3(s * 0.14, 0.05, 0.62), Vector3(s * 0.2, 0.04, 0.9)], [0.04, 0.05, 0.04], 4, k(SETA, 2.0))
	b(o, Vector3(0, 0.03, -0.02), Vector3(0.3, 0.015, 0.16), LINO, Vector3(0, 8, 0))
