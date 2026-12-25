class_name InterniPezzi
extends RefCounted
## IL KIT DEGLI INTERNI (25 dic): gli arredi propri di ogni luogo. Come il kit della prigione, ogni tipo diventa una cartella di
## scene in scenes/oggetti/<tipo>/ (le scrive interni_rifai.gd, solo se mancano): da li' in poi si modificano in Godot.
## Origine alla base, al centro dell'ingombro; fronte verso +Z (la stanza), schiena al muro.
## tipo -> [nome, ingombro in celle (x lungo il muro, y profondita'; zero = non blocca), varianti]
const TIPI := {
	# cripta del cimitero e mausolei
	"catafalco": ["Catafalco col morto velato", Vector2i(3, 1), 2], "ossario": ["Muro d'ossa", Vector2i(2, 1), 2], "statua_velata": ["Statua velata", Vector2i(1, 1), 2],
	"clessidra": ["Clessidra del Falciatore", Vector2i(1, 1), 1], "ceri": ["Ceri votivi", Vector2i(1, 1), 3], "teschi": ["Mucchio di teschi", Vector2i(1, 1), 3],
	# cattedrale sommersa e cappelle
	"colonna_rotta": ["Colonna spezzata", Vector2i(1, 1), 3], "colonna_navata": ["Colonna della navata", Vector2i(1, 1), 1], "banco_marcio": ["Banco marcio", Vector2i(3, 1), 3],
	"acquasantiera": ["Acquasantiera", Vector2i(1, 1), 2], "organo": ["Organo a canne", Vector2i(4, 1), 1], "angelo_sommerso": ["Angelo sommerso", Vector2i(1, 1), 2],
	"confessionale": ["Confessionale", Vector2i(2, 1), 1], "leggio": ["Leggio", Vector2i(1, 1), 1],
	# forge profonde e fucine
	"crogiolo": ["Crogiolo colmo", Vector2i(2, 2), 2], "mantice": ["Mantice", Vector2i(2, 1), 1], "carrello_miniera": ["Carrello sul binario", Vector2i(2, 1), 2],
	"stampi": ["Stampi e lingotti", Vector2i(2, 1), 2], "scoria": ["Cumulo di scoria", Vector2i(1, 1), 2], "fornace_muro": ["Fornace a muro", Vector2i(2, 1), 2],
	"vasca_tempra": ["Vasca di tempra", Vector2i(2, 1), 1],
	# covo dell'impiccato
	"cappio": ["Cappio con lo sgabello", Vector2i(1, 1), 3], "impiccato_sacco": ["Impiccato nel sacco", Vector2i(1, 1), 3], "orologio_fermo": ["Pendola ferma", Vector2i(1, 1), 2],
	"ceppaia": ["Ceppaia viva", Vector2i(2, 1), 3], "banco_giudice": ["Banco del giudice", Vector2i(3, 1), 1],
	# caverne della melma
	"stalagmiti": ["Stalagmiti", Vector2i(1, 1), 3], "uova_melma": ["Uova di melma", Vector2i(1, 1), 3], "funghi_luce": ["Funghi luminosi", Vector2i(1, 1), 3],
	"carcassa_sciolta": ["Carcassa sciolta", Vector2i(2, 1), 2], "colonna_melma": ["Colonna di melma", Vector2i(1, 1), 2],
	# trono di ghiaccio
	"cristalli_ghiaccio": ["Cristalli di ghiaccio", Vector2i(1, 1), 3], "congelato": ["Guerriero nel ghiaccio", Vector2i(1, 1), 3], "colonna_ghiaccio": ["Colonna di ghiaccio", Vector2i(1, 1), 2],
	"trono_ghiaccio": ["Trono di ghiaccio", Vector2i(3, 2), 1], "lance_gelate": ["Lance nella neve", Vector2i(1, 1), 2],
	# campanile caduto e torri
	"campana_spezzata": ["Campana spezzata", Vector2i(2, 2), 1], "travi_crollate": ["Travi crollate", Vector2i(2, 1), 3], "ingranaggio_rotto": ["Ingranaggio dell'orologio", Vector2i(2, 1), 2],
	"corda_campana": ["Matassa di corda", Vector2i(1, 1), 2], "rastrelliera_frecce": ["Rastrelliera di frecce", Vector2i(2, 1), 1], "scala_legno": ["Scala a pioli", Vector2i(1, 1), 1],
	# cripta del Signore
	"specchio_signore": ["Specchio annerito", Vector2i(2, 1), 2], "trono_nero": ["Trono nero", Vector2i(3, 2), 1], "orologi_debito": ["Orologi del debito", Vector2i(2, 1), 2],
	"libro_debiti": ["Libro dei debiti", Vector2i(1, 1), 1], "bara_signore": ["Bara di velluto", Vector2i(3, 1), 2],
	# Sanatorio di Vetro
	"letto_ferro": ["Letto di ferro", Vector2i(2, 1), 3], "tavolo_operatorio": ["Tavolo operatorio", Vector2i(2, 1), 1], "armadio_vetri": ["Armadio dei barattoli", Vector2i(2, 1), 2],
	"paravento": ["Paravento", Vector2i(2, 1), 2], "poltrona_cinghie": ["Poltrona con le cinghie", Vector2i(1, 1), 1],
	# case: i mobili di tutti
	"camino": ["Camino di pietra", Vector2i(2, 1), 2], "letto_casa": ["Letto contadino", Vector2i(2, 1), 3], "credenza": ["Credenza", Vector2i(2, 1), 3], "tavolo_casa": ["Tavolo apparecchiato", Vector2i(2, 1), 3],
	"sedia_casa": ["Sedia impagliata", Vector2i(1, 1), 2], "lume_casa": ["Lume a olio", Vector2i(1, 1), 1],
	# case: chi ci abita
	"telaio": ["Telaio", Vector2i(2, 1), 1], "madia_pane": ["Madia col pane", Vector2i(2, 1), 2], "reti_pesca": ["Reti e pesce secco", Vector2i(2, 1), 2], "pelle_tesa": ["Pelle tesa", Vector2i(2, 1), 2],
	"banco_erbe": ["Banco dell'erborista", Vector2i(2, 1), 2], "banco_orologiaio": ["Banco dell'orologiaio", Vector2i(2, 1), 1], "banco_falegname": ["Banco del falegname", Vector2i(2, 1), 1],
	"attrezzi_miniera": ["Attrezzi da miniera", Vector2i(2, 1), 1], "culla": ["Culla", Vector2i(1, 1), 1], "bare_nuove": ["Bare da finire", Vector2i(2, 1), 1], "candele_appese": ["Candele ad asciugare", Vector2i(2, 1), 1],
	"scrittoio": ["Scrittoio", Vector2i(2, 1), 1],
	"paiolo": ["Paiolo sul treppiede", Vector2i(1, 1), 2], "guardaroba": ["Armadio", Vector2i(2, 1), 2], "tappeto_casa": ["Tappeto tessuto", Vector2i(3, 2), 3],
	"arca_ossa": ["Cassetta d'ossa", Vector2i(1, 1), 2], "cippo": ["Cippo con la croce", Vector2i(1, 1), 2],
	# Castel Malora (castello.gd)
	"scalone": ["Scalone d'onore", Vector2i(5, 3), 1], "tavola_festa": ["Tavola della festa", Vector2i(7, 2), 1], "ritratto": ["Ritratto dei Malora", Vector2i(0, 0), 5],
	"libreria": ["Libreria", Vector2i(2, 1), 3], "letto_baldacchino": ["Letto a baldacchino", Vector2i(2, 2), 1], "cavallo_dondolo": ["Cavallo a dondolo", Vector2i(1, 1), 1],
	"armatura": ["Armatura vuota", Vector2i(1, 1), 2], "orologio_malora": ["L'orologio che ferma l'ora", Vector2i(5, 2), 1], "bara_bimba": ["Bara bianca", Vector2i(2, 1), 1],
	"spinetta": ["Spinetta", Vector2i(2, 1), 1],
}

## la luce che fanno gli arredi accesi: tipo -> [energia, colore] (gli altri prendono quella delle torce dell'area)
const LUCI := {"scoria": [1.5, Color(1.0, 0.56, 0.3)], "ceri": [1.1, Color(1.0, 0.68, 0.36)], "catafalco": [1.0, Color(1.0, 0.68, 0.36)], "acquasantiera": [0.9, Color(0.25, 0.85, 0.85)], "leggio": [0.9, Color(1.0, 0.68, 0.36)],
	"crogiolo": [1.8, Color(1.0, 0.54, 0.28)], "stampi": [0.8, Color(1.0, 0.54, 0.28)], "fornace_muro": [1.7, Color(1.0, 0.56, 0.3)], "banco_giudice": [1.0, Color(1.0, 0.66, 0.34)],
	"uova_melma": [0.9, Color(0.55, 1.0, 0.25)], "funghi_luce": [0.95, Color(0.35, 0.95, 0.65)], "cristalli_ghiaccio": [1.4, Color(0.4, 0.7, 1.0)], "trono_ghiaccio": [1.8, Color(0.5, 0.78, 1.0)],
	"trono_nero": [1.8, Color(1.0, 0.3, 0.18)], "libro_debiti": [1.2, Color(1.0, 0.55, 0.28)], "tavolo_operatorio": [1.9, Color(0.75, 1.0, 0.95)],
	"camino": [2.0, Color(1.0, 0.56, 0.24)], "lume_casa": [1.2, Color(1.0, 0.72, 0.4)],
	"tavola_festa": [1.7, Color(1.0, 0.7, 0.4)], "orologio_malora": [1.6, Color(0.55, 0.8, 1.0)], "bara_bimba": [1.1, Color(0.75, 0.85, 1.0)], "spinetta": [0.9, Color(1.0, 0.7, 0.42)]}

const PIETRA := Color(0.3, 0.29, 0.29)
const MARMO := Color(0.44, 0.45, 0.43)
const NERO := Color(0.02, 0.018, 0.022)
const FERRO := Color(0.13, 0.125, 0.13)
const RUGGINE := Color(0.3, 0.16, 0.09)
const LEGNO := Color(0.27, 0.18, 0.11)
const SCURO := Color(0.15, 0.1, 0.07)
const OSSO := Color(0.6, 0.55, 0.44)
const ORO := Color(0.58, 0.42, 0.14)
const TELA := Color(0.46, 0.42, 0.35)
const CERA := Color(0.72, 0.66, 0.5)
const CORDA := Color(0.42, 0.34, 0.21)
const VERDE := Color(0.11, 0.16, 0.08)
const ROSSO := Color(0.33, 0.045, 0.055)
const GHIACCIO := Color(0.36, 0.52, 0.66)
const FIAMMA := Color(1.0, 0.66, 0.28, 0.12)
const FUSO := Color(0.85, 0.24, 0.04, 0.6)
const MELMA := Color(0.2, 0.38, 0.07, 0.84)

static var _luci: Array


static func build(tipo: String, o: W3DBuilder, r: RandomNumberGenerator, cols: Array, lamps: Array) -> bool:
	if not TIPI.has(tipo):
		return false
	o.auto_mat = true
	o.sat = 1.1
	o.con = 1.05
	_luci = lamps
	var n0 := o.v.size()
	Callable(InterniPezzi, "_" + tipo).call(o, r)
	o.segna_disegno(n0)
	var f: Vector2i = TIPI[tipo][1]
	cols.append(["b", Vector2.ZERO, Vector2(f) * 0.5, 0.0])
	return true


# ------------------------------------------------------------------ attrezzi: p = posto, s = misure, g = rotazione (gradi)
static func b(o: W3DBuilder, p: Vector3, s: Vector3, c: Color, g := Vector3.ZERO, j := 0.07) -> void:
	o.box(Transform3D(Basis.from_euler(g * PI / 180.0), p), s, c, j)


static func ci(o: W3DBuilder, p: Vector3, rb: float, rt: float, h: float, c: Color, seg := 8, g := Vector3.ZERO) -> void:
	o.cyl(Transform3D(Basis.from_euler(g * PI / 180.0), p), rb, rt, h, seg, c, 0.06)


static func pl(o: W3DBuilder, p: Vector3, r: Vector3, c: Color, seg := 8, rings := 5) -> void:
	o.palla(p, r, c, seg, rings)


static func k(c: Color, f: float) -> Color:
	return Color(minf(c.r * f, 1), minf(c.g * f, 1), minf(c.b * f, 1), c.a)


static func fiamma(o: W3DBuilder, p: Vector3, h: float, col := FIAMMA) -> void:
	o.shard(p, p + Vector3(0, h, 0), h * 0.2, h * 0.18, col, 0.35, 0.0, 0.05)


static func cero(o: W3DBuilder, p: Vector3, h: float, acceso := true) -> void:
	ci(o, p, 0.055, 0.045, h, CERA, 6)
	if acceso:
		fiamma(o, p + Vector3(0, h, 0), 0.17)


static func luce(p: Vector3) -> void:
	_luci.append(Vector4(p.x, p.y, p.z, 1.0))


static func teschio(o: W3DBuilder, p: Vector3, s := 0.24) -> void:
	pl(o, p, Vector3(s * 0.5, s * 0.48, s * 0.56), OSSO, 7, 4)
	b(o, p + Vector3(0, -s * 0.38, s * 0.3), Vector3(s * 0.55, s * 0.3, s * 0.4), k(OSSO, 0.85))
	for x in [-1.0, 1.0]:
		b(o, p + Vector3(x * s * 0.2, 0.0, s * 0.52), Vector3(s * 0.22, s * 0.22, s * 0.1), NERO)


static func lama(o: W3DBuilder, a: Vector3, c: Vector3, w: float, col: Color) -> void:      # un'asta fra due punti
	o.tubo([a, c], [w, w * 0.9], 5, col, 0.05)


# ------------------------------------------------------------------ cripta
static func _catafalco(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.12, 0), Vector3(2.9, 0.24, 1.1), k(PIETRA, 0.8))
	b(o, Vector3(0, 0.42, 0), Vector3(2.5, 0.4, 0.85), PIETRA)
	b(o, Vector3(0, 0.66, 0), Vector3(2.75, 0.1, 1.0), k(PIETRA, 1.25))
	var t := k(TELA, 0.95)      # il velo, che prende la forma di chi c'e' sotto
	pl(o, Vector3(-1.0, 0.86, 0), Vector3(0.22, 0.2, 0.2), t)
	pl(o, Vector3(-0.45, 0.82, 0), Vector3(0.5, 0.2, 0.34), t)
	pl(o, Vector3(0.4, 0.78, 0), Vector3(0.75, 0.14, 0.26), k(t, 0.95))
	pl(o, Vector3(1.12, 0.84, 0), Vector3(0.13, 0.2, 0.22), t)
	for x in [-0.8, 0.0, 0.75]:
		b(o, Vector3(x, 0.56, 0.51), Vector3(0.5, 0.34, 0.03), k(t, 0.8), Vector3(4, 0, r.randf_range(-5, 5)))
	b(o, Vector3(0.05, 0.62, 0.53), Vector3(0.09, 0.42, 0.07), OSSO, Vector3(0, 0, 8))      # un braccio e' scivolato fuori
	cero(o, Vector3(-1.3, 0.71, 0.38), 0.24)
	cero(o, Vector3(1.3, 0.71, 0.38), 0.17)
	luce(Vector3(0, 1.5, 0.6))


static func _ossario(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.8, -0.3), Vector3(1.95, 1.6, 0.35), k(PIETRA, 0.5))
	for y in 5:
		if y % 2 == 0:
			for i in 7:      # femori di testa
				pl(o, Vector3(-0.84 + i * 0.28, 0.16 + y * 0.31, 0.05 + r.randf_range(-0.04, 0.05)), Vector3(0.11, 0.1, 0.24), k(OSSO, r.randf_range(0.7, 1.0)), 6, 4)
		else:
			for i in 6:
				teschio(o, Vector3(-0.78 + i * 0.31 + r.randf_range(-0.03, 0.03), 0.17 + y * 0.31, 0.07), 0.29)
	b(o, Vector3(0, 1.66, -0.15), Vector3(2.05, 0.12, 0.7), PIETRA)
	teschio(o, Vector3(-0.35, 1.88, -0.05), 0.3)


static func _statua_velata(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.2, 0), Vector3(0.95, 0.4, 0.95), k(PIETRA, 0.9))
	var m := MARMO
	ci(o, Vector3(0, 0.4, 0), 0.42, 0.24, 1.2, m, 9)
	pl(o, Vector3(0, 1.5, 0), Vector3(0.34, 0.24, 0.24), m)
	pl(o, Vector3(0, 1.86, 0.08), Vector3(0.21, 0.27, 0.23), k(m, 1.05))
	o.tubo([Vector3(-0.3, 1.5, 0.05), Vector3(-0.3, 1.25, 0.28), Vector3(-0.04, 1.42, 0.36)], [0.1, 0.09, 0.06], 6, m)
	o.tubo([Vector3(0.3, 1.5, 0.05), Vector3(0.3, 1.25, 0.28), Vector3(0.04, 1.42, 0.36)], [0.1, 0.09, 0.06], 6, m)
	for i in 7:      # le pieghe del velo
		var a := TAU * i / 7.0
		o.tubo([Vector3(cos(a) * 0.18, 1.95, 0.05 + sin(a) * 0.18), Vector3(cos(a) * 0.36, 1.2, sin(a) * 0.32), Vector3(cos(a) * 0.46, 0.42, sin(a) * 0.46)], [0.03, 0.045, 0.06], 4, k(m, r.randf_range(0.8, 0.95)))


static func _clessidra(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	for y in [0.08, 1.92]:
		b(o, Vector3(0, y, 0), Vector3(0.9, 0.16, 0.9), SCURO)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		ci(o, Vector3(cos(a) * 0.5, 0.1, sin(a) * 0.5), 0.05, 0.05, 1.8, ORO, 6)
	var v := Color(0.4, 0.5, 0.48, 0.93)
	ci(o, Vector3(0, 0.16, 0), 0.36, 0.05, 0.84, v, 9)
	ci(o, Vector3(0, 1.0, 0), 0.05, 0.36, 0.84, v, 9)
	ci(o, Vector3(0, 0.17, 0), 0.4, 0.06, 0.42, OSSO, 9)      # la sabbia e' quasi tutta sotto
	ci(o, Vector3(0, 1.78, 0), 0.0, 0.3, 0.1, OSSO, 9)
	teschio(o, Vector3(0, 2.13, 0), 0.32)


static func _teschi(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	for i in 7:
		var a := TAU * i / 5.0 + r.randf_range(-0.3, 0.3)
		var d := r.randf_range(0.2, 0.34) if i < 5 else 0.07
		teschio(o, Vector3(cos(a) * d, 0.12 if i < 5 else 0.3 + 0.08 * (i - 5), sin(a) * d), r.randf_range(0.22, 0.28))
	for i in 4:
		var a := r.randf() * TAU
		var c := Vector3(r.randf_range(-0.3, 0.3), 0.05, r.randf_range(-0.3, 0.3))
		lama(o, c - Vector3(cos(a), 0, sin(a)) * 0.24, c + Vector3(cos(a), 0, sin(a)) * 0.24, 0.035, k(OSSO, 0.8))


static func _ceri(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	pl(o, Vector3(0, 0.05, 0), Vector3(0.44, 0.09, 0.4), k(CERA, 0.75), 9, 4)
	for i in 8:
		var a := r.randf() * TAU
		var d := r.randf_range(0.05, 0.36)
		cero(o, Vector3(cos(a) * d, 0.05, sin(a) * d), r.randf_range(0.14, 0.55), r.randf() < 0.75)
	luce(Vector3(0, 0.9, 0))


# ------------------------------------------------------------------ cattedrale sommersa, cappelle
static func _colonna_rotta(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.12, 0), Vector3(1.0, 0.24, 1.0), k(MARMO, 0.8))
	var h := r.randf_range(0.7, 1.7)
	ci(o, Vector3(0, 0.24, 0), 0.4, 0.36, h, MARMO, 10)
	for i in 3:
		o.shard(Vector3(r.randf_range(-0.2, 0.2), h, r.randf_range(-0.2, 0.2)), Vector3(r.randf_range(-0.25, 0.25), h + r.randf_range(0.4, 0.75), r.randf_range(-0.25, 0.25)), 0.2, 0.17, k(MARMO, 0.9), 0.3)
	ci(o, Vector3(0, 0.24, 0), 0.42, 0.4, 0.4, VERDE, 10)
	pl(o, Vector3(0.36, 0.1, 0.36), Vector3(0.2, 0.13, 0.17), k(MARMO, 0.9), 6, 4)


static func _colonna_navata(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.12, 0), Vector3(1.0, 0.24, 1.0), k(MARMO, 0.8))
	ci(o, Vector3(0, 0.24, 0), 0.27, 0.25, 2.5, MARMO, 8)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		ci(o, Vector3(cos(a) * 0.27, 0.24, sin(a) * 0.27), 0.12, 0.11, 2.5, k(MARMO, 1.12), 7)
	ci(o, Vector3(0, 0.24, 0), 0.43, 0.42, 0.42, VERDE, 10)
	ci(o, Vector3(0, 2.72, 0), 0.38, 0.56, 0.3, MARMO, 8)
	b(o, Vector3(0, 3.1, 0), Vector3(1.05, 0.16, 1.05), k(MARMO, 1.2), Vector3(0, 45, 0))


static func _banco_marcio(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var l := k(LEGNO, 0.75)
	var g := r.randf_range(-3, 3)
	b(o, Vector3(0, 0.46, 0.05), Vector3(2.8, 0.09, 0.44), l, Vector3(0, 0, g))
	b(o, Vector3(0.05, 0.82, -0.24), Vector3(2.7, 0.3, 0.07), k(l, 1.15), Vector3(-10, 0, g))
	b(o, Vector3(-0.2, 1.08, -0.29), Vector3(2.2, 0.12, 0.1), k(l, 1.3), Vector3(-10, 0, g))
	for x in [-1.3, 0.0, 1.3]:
		b(o, Vector3(x, 0.45, -0.05), Vector3(0.12, 0.9, 0.55), k(l, 0.75), Vector3(0, 0, r.randf_range(-4, 4)))
	for i in 6:      # alghe rimaste a secco sulla spalliera
		var x := r.randf_range(-1.2, 1.2)
		o.tubo([Vector3(x, 0.98, -0.2), Vector3(x + 0.05, 0.7, 0.0), Vector3(x + r.randf_range(-0.15, 0.15), 0.35, 0.3)], [0.05, 0.04, 0.01], 4, k(VERDE, r.randf_range(0.8, 1.7)))


static func _acquasantiera(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	ci(o, Vector3.ZERO, 0.4, 0.3, 0.16, k(MARMO, 0.8), 8)
	ci(o, Vector3(0, 0.16, 0), 0.16, 0.13, 0.66, MARMO, 8)
	ci(o, Vector3(0, 0.8, 0), 0.2, 0.47, 0.3, k(MARMO, 1.1), 10)
	ci(o, Vector3(0, 1.09, 0), 0.38, 0.38, 0.03, Color(0.05, 0.24, 0.25, 0.88), 10)
	for i in 5:
		var a := TAU * i / 5.0
		o.tubo([Vector3(cos(a) * 0.44, 1.1, sin(a) * 0.44), Vector3(cos(a) * 0.5, 0.7, sin(a) * 0.5), Vector3(cos(a) * 0.45, 0.4, sin(a) * 0.45)], [0.05, 0.04, 0.01], 4, k(VERDE, 1.3))
	luce(Vector3(0, 1.6, 0))


static func _organo(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.6, -0.1), Vector3(3.8, 1.2, 0.75), SCURO)
	b(o, Vector3(0, 0.95, 0.36), Vector3(1.6, 0.1, 0.34), LEGNO)
	for i in 14:
		b(o, Vector3(-0.68 + i * 0.105, 1.02, 0.38), Vector3(0.09, 0.04, 0.26), OSSO if r.randf() > 0.15 else NERO)
	for i in 15:
		var u := absf(i - 7.0) / 7.0
		var hh := 1.5 + 1.1 * (1.0 - absf(u - 0.55) * 1.5)
		if r.randf() < 0.14:
			hh *= 0.45
		ci(o, Vector3(-1.72 + i * 0.246, 1.2, -0.12), 0.1, 0.105, hh, Color(0.3, 0.33, 0.29).lerp(Color(0.13, 0.27, 0.22), r.randf() * 0.8), 7, Vector3(0, 0, r.randf_range(-2, 2)))
		b(o, Vector3(-1.72 + i * 0.246, 1.42, -0.01), Vector3(0.1, 0.1, 0.03), NERO)
	for x in [-1.92, 1.92]:
		b(o, Vector3(x, 1.4, -0.1), Vector3(0.18, 2.8, 0.7), SCURO)
	b(o, Vector3(0, 0.05, 0.42), Vector3(3.9, 0.1, 0.16), VERDE)


static func _angelo_sommerso(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.16, 0), Vector3(0.95, 0.32, 0.95), k(MARMO, 0.75))
	ci(o, Vector3(0, 0.32, 0), 0.34, 0.2, 1.1, MARMO, 8)
	ci(o, Vector3(0, 0.32, 0), 0.37, 0.32, 0.36, VERDE, 8)
	pl(o, Vector3(0, 1.45, 0), Vector3(0.27, 0.24, 0.2), MARMO)
	if r.randf() < 0.5:
		pl(o, Vector3(0, 1.84, 0.05), Vector3(0.16, 0.2, 0.18), MARMO)
	else:
		b(o, Vector3(0, 1.68, 0), Vector3(0.16, 0.12, 0.16), k(MARMO, 0.7))
		pl(o, Vector3(0.34, 0.42, 0.3), Vector3(0.16, 0.17, 0.18), MARMO)      # la testa e' ai suoi piedi
	for s in [-1.0, 1.0]:
		var l := 1.0 if s < 0 else 0.55
		for q in 4:
			o.tubo([Vector3(s * 0.12, 1.5 - q * 0.08, -0.18), Vector3(s * (0.45 + q * 0.03) * l, 1.75 - q * 0.17, -0.3), Vector3(s * (0.72 - q * 0.06) * l, 1.35 - q * 0.24, -0.28)], [0.08, 0.09, 0.02], 4, k(MARMO, 1.1 - q * 0.08))
		o.tubo([Vector3(s * 0.24, 1.5, 0.02), Vector3(s * 0.3, 1.2, 0.2), Vector3(s * 0.12, 1.15, 0.42)], [0.08, 0.07, 0.05], 5, MARMO)


static func _confessionale(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 1.1, -0.3), Vector3(1.95, 2.2, 0.3), SCURO)
	for x in [-0.95, -0.32, 0.32, 0.95]:
		b(o, Vector3(x, 1.1, 0.05), Vector3(0.12, 2.2, 0.85), LEGNO)
	b(o, Vector3(0, 2.25, 0.05), Vector3(2.1, 0.18, 1.0), k(LEGNO, 1.2))
	b(o, Vector3(0, 2.5, 0.05), Vector3(0.9, 0.36, 0.7), LEGNO)
	for i in 4:
		b(o, Vector3(-0.22 + i * 0.145, 1.2, 0.38), Vector3(0.12, 1.9, 0.06), k(ROSSO, 0.8 + 0.15 * (i % 2)))
	for x in [-0.63, 0.63]:
		b(o, Vector3(x, 0.4, 0.05), Vector3(0.5, 0.08, 0.7), k(LEGNO, 0.8))


static func _leggio(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	ci(o, Vector3.ZERO, 0.34, 0.24, 0.12, SCURO, 8)
	ci(o, Vector3(0, 0.1, 0), 0.08, 0.07, 1.0, LEGNO, 6)
	b(o, Vector3(0, 1.18, 0), Vector3(0.74, 0.06, 0.52), LEGNO, Vector3(28, 0, 0))
	for s in [-1.0, 1.0]:
		b(o, Vector3(s * 0.17, 1.26, 0), Vector3(0.32, 0.05, 0.42), CERA, Vector3(28, 0, s * 7))
	cero(o, Vector3(0.36, 1.3, -0.18), 0.2)
	luce(Vector3(0, 1.8, 0))


# ------------------------------------------------------------------ forge
static func _crogiolo(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	for s in [-0.86, 0.86]:
		b(o, Vector3(s, 0.75, 0), Vector3(0.2, 1.5, 0.34), FERRO)
		b(o, Vector3(s, 0.08, 0), Vector3(0.34, 0.16, 1.4), FERRO)
	ci(o, Vector3(0, 0.3, 0), 0.42, 0.74, 0.95, Color(0.17, 0.12, 0.1), 10)
	ci(o, Vector3(0, 1.2, 0), 0.78, 0.76, 0.12, RUGGINE, 10)
	ci(o, Vector3(0, 1.22, 0), 0.66, 0.66, 0.06, FUSO, 10)
	for i in 3:
		pl(o, Vector3(r.randf_range(-0.35, 0.35), 1.29, r.randf_range(-0.35, 0.35)), Vector3(0.17, 0.03, 0.12), Color(0.2, 0.07, 0.04), 6, 3)
	b(o, Vector3(0.1, 0.72, 0.68), Vector3(0.14, 0.95, 0.06), Color(0.85, 0.24, 0.04, 0.6), Vector3(-17, 0, 0))      # cola da un lato
	luce(Vector3(0, 2.0, 0))


static func _mantice(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	for s in [-0.8, 0.8]:
		b(o, Vector3(s, 0.4, 0), Vector3(0.14, 0.8, 0.8), LEGNO)
	b(o, Vector3(0, 0.62, 0), Vector3(1.5, 0.1, 0.78), LEGNO)
	for i in 4:
		b(o, Vector3(0.05, 0.72 + i * 0.1, 0), Vector3(1.3 - i * 0.03, 0.06, 0.7 - i * 0.02), k(Color(0.24, 0.12, 0.07), 1.2 if i % 2 == 0 else 0.7), Vector3(0, 0, i * 3.5))
	b(o, Vector3(0.05, 1.18, 0), Vector3(1.42, 0.1, 0.8), k(LEGNO, 1.2), Vector3(0, 0, 15))
	ci(o, Vector3(-0.75, 0.75, 0), 0.12, 0.05, 0.45, FERRO, 7, Vector3(0, 0, 90))
	lama(o, Vector3(0.65, 1.35, 0), Vector3(0.95, 1.75, 0), 0.05, FERRO)


static func _carrello_miniera(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	for z in [-0.32, 0.32]:
		b(o, Vector3(0, 0.07, z), Vector3(2.0, 0.09, 0.08), k(FERRO, 1.8))
	for i in 5:
		b(o, Vector3(-0.8 + i * 0.4, 0.03, 0), Vector3(0.16, 0.05, 0.96), SCURO, Vector3(0, r.randf_range(-5, 5), 0))
	for x in [-0.42, 0.42]:
		for z in [-0.34, 0.34]:
			ci(o, Vector3(x, 0.26, z - 0.04), 0.17, 0.17, 0.08, FERRO, 9, Vector3(90, 0, 0))
	for z in [-0.38, 0.38]:
		b(o, Vector3(0, 0.68, z), Vector3(1.3, 0.56, 0.08), RUGGINE, Vector3(signf(z) * 9, 0, 0))
	for x in [-0.62, 0.62]:
		b(o, Vector3(x, 0.68, 0), Vector3(0.08, 0.56, 0.78), k(RUGGINE, 0.85))
	b(o, Vector3(0, 0.44, 0), Vector3(1.2, 0.08, 0.7), FERRO)
	for i in 7:
		var caldo := r.randf() < 0.3
		o.rock(Vector3(r.randf_range(-0.42, 0.42), 0.84 + r.randf() * 0.12, r.randf_range(-0.2, 0.2)), Vector3(0.36, 0.3, 0.32), Color(0.6, 0.14, 0.03, 0.84) if caldo else Color(0.15, 0.13, 0.13), 0.1, 0.3, r.randf() * TAU)


static func _stampi(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.3, 0), Vector3(1.9, 0.6, 0.85), Color(0.22, 0.17, 0.15))
	for i in 5:
		b(o, Vector3(-0.7 + i * 0.35, 0.61, 0.05), Vector3(0.24, 0.05, 0.62), NERO)
		if r.randf() < 0.55:
			b(o, Vector3(-0.7 + i * 0.35, 0.635, 0.05), Vector3(0.2, 0.04, 0.56), Color(0.7, 0.16, 0.03, 0.78 + r.randf() * 0.1))
	for i in 4:
		b(o, Vector3(-0.6 + i * 0.13, 0.74 + (i % 2) * 0.12, -0.28), Vector3(0.42, 0.11, 0.18), k(FERRO, 1.9), Vector3(0, r.randf_range(-20, 20), 0))
	luce(Vector3(0, 1.3, 0.2))


static func _scoria(o: W3DBuilder, r: RandomNumberGenerator) -> void:      # braciere di pietra: un catino scuro col fuoco basso dentro
	ci(o, Vector3(0, 0, 0), 0.4, 0.3, 0.3, Color(0.17, 0.15, 0.15), 8)
	ci(o, Vector3(0, 0.3, 0), 0.34, 0.48, 0.3, Color(0.21, 0.18, 0.175), 8)
	ci(o, Vector3(0, 0.56, 0), 0.4, 0.38, 0.05, Color(0.6, 0.13, 0.025, 0.82), 8)
	for i in 7:
		var a := TAU * i / 7.0
		o.rock(Vector3(cos(a) * 0.25, 0.63, sin(a) * 0.25), Vector3(0.2, 0.14, 0.18), k(Color(0.14, 0.11, 0.11), r.randf_range(0.8, 1.4)), 0.1, 0.3, a)
	luce(Vector3(0, 1.1, 0))


static func _fornace_muro(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var m := Color(0.3, 0.15, 0.1)
	for y in 7:
		for i in 4:
			var x := -0.72 + i * 0.48 + (0.12 if y % 2 == 0 else -0.12)
			if y < 4 and absf(x) < 0.5:
				continue
			b(o, Vector3(x, 0.14 + y * 0.27, 0.0), Vector3(0.45, 0.24, 0.85), k(m, r.randf_range(0.65, 1.2)))
	b(o, Vector3(0, 0.62, -0.1), Vector3(1.0, 1.1, 0.6), Color(0.07, 0.03, 0.025))
	b(o, Vector3(0, 1.16, 0.44), Vector3(1.3, 0.14, 0.1), FERRO)
	for i in 5:
		pl(o, Vector3(-0.32 + i * 0.16, 0.14, 0.22), Vector3(0.13, 0.1, 0.16), Color(0.85, 0.25, 0.05, 0.6), 6, 4)
	for i in 3:
		fiamma(o, Vector3(-0.24 + i * 0.24, 0.16, 0.26), r.randf_range(0.6, 0.95), Color(0.95, 0.36, 0.08, 0.5))
	ci(o, Vector3(0, 1.98, -0.05), 0.46, 0.27, 0.8, k(m, 0.7), 8)
	luce(Vector3(0, 1.1, 0.9))


static func _vasca_tempra(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	for z in [-0.38, 0.38]:
		b(o, Vector3(0, 0.36, z), Vector3(1.8, 0.72, 0.1), LEGNO)
	for x in [-0.88, 0.88]:
		b(o, Vector3(x, 0.36, 0), Vector3(0.1, 0.72, 0.84), LEGNO)
	for x in [-0.55, 0.55]:
		b(o, Vector3(x, 0.36, 0), Vector3(0.08, 0.76, 0.9), FERRO)
	b(o, Vector3(0, 0.58, 0), Vector3(1.7, 0.04, 0.7), Color(0.05, 0.1, 0.12))
	b(o, Vector3(0.2, 0.74, 0.1), Vector3(0.08, 0.95, 0.05), k(FERRO, 2.4), Vector3(0, 20, 52))
	b(o, Vector3(-0.2, 0.42, 0.06), Vector3(0.09, 0.4, 0.05), Color(1.0, 0.35, 0.1, 0.5), Vector3(0, 20, 52))


# ------------------------------------------------------------------ covo dell'impiccato
static func _forca(o: W3DBuilder, r: RandomNumberGenerator) -> void:      # il ramo morto da cui pende la corda
	o.tubo([Vector3(-0.3, 0, -0.35), Vector3(-0.38, 1.1, -0.4), Vector3(-0.2, 2.2, -0.35), Vector3(0.05, 2.75, -0.1), Vector3(0.35, 2.85, 0.25)], [0.2, 0.15, 0.13, 0.1, 0.04], 6, k(SCURO, 1.1), 0.18)
	o.tubo([Vector3(-0.28, 2.0, -0.36), Vector3(-0.55, 2.5, -0.25), Vector3(-0.5, 2.9, 0.1)], [0.08, 0.05, 0.01], 5, SCURO, 0.18)
	for i in 4:
		var a := TAU * i / 4.0 + r.randf()
		o.tubo([Vector3(-0.3, 0.25, -0.35), Vector3(-0.3 + cos(a) * 0.3, 0.08, -0.35 + sin(a) * 0.3), Vector3(-0.3 + cos(a) * 0.6, 0.02, -0.35 + sin(a) * 0.6)], [0.12, 0.08, 0.02], 5, SCURO)


static func _nodo(o: W3DBuilder, y: float) -> void:
	lama(o, Vector3(0.1, 2.78, 0.0), Vector3(0.1, y + 0.3, 0.05), 0.035, CORDA)
	var pts: Array = []
	var rr: Array = []
	for i in 9:
		var a := TAU * i / 8.0 + PI * 0.5
		pts.append(Vector3(0.1 + cos(a) * 0.17, y + 0.06 + sin(a) * 0.23, 0.05))
		rr.append(0.035)
	o.tubo(pts, rr, 5, CORDA, 0.05, false)
	ci(o, Vector3(0.1, y + 0.27, 0.05), 0.06, 0.055, 0.2, k(CORDA, 0.8), 6)


static func _cappio(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	_forca(o, r)
	_nodo(o, 1.55)
	var g := Vector3(0, r.randf() * 90, 86) if r.randf() < 0.6 else Vector3(0, 20, 0)      # lo sgabello, quasi sempre rovesciato
	var t := Basis.from_euler(g * PI / 180.0)
	var base := Vector3(0.12, 0.26 if g.z > 1 else 0.0, 0.18)
	o.box(Transform3D(t, base + t * Vector3(0, 0.45, 0)), Vector3(0.44, 0.07, 0.4), LEGNO)
	for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		o.box(Transform3D(t, base + t * Vector3(s.x * 0.16, 0.22, s.y * 0.14)), Vector3(0.06, 0.44, 0.06), LEGNO)


static func _impiccato_sacco(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	_forca(o, r)
	var x := 0.1
	var g := r.randf_range(-0.12, 0.12)
	lama(o, Vector3(x, 2.78, 0), Vector3(x, 1.95, 0.05), 0.035, CORDA)
	pl(o, Vector3(x + g, 1.75, 0.08), Vector3(0.17, 0.21, 0.18), k(TELA, 0.8))      # il sacco in testa
	ci(o, Vector3(x + g * 0.5, 1.52, 0.05), 0.12, 0.09, 0.08, CORDA, 7)
	var veste := [Color(0.13, 0.12, 0.13), Color(0.2, 0.13, 0.09), Color(0.13, 0.16, 0.11)][r.randi() % 3] as Color
	pl(o, Vector3(x, 1.25, 0.05), Vector3(0.24, 0.32, 0.17), veste)
	for s in [-1.0, 1.0]:
		o.tubo([Vector3(x + s * 0.2, 1.46, 0.05), Vector3(x + s * 0.27, 1.12, 0.05), Vector3(x + s * 0.23, 0.82, 0.1)], [0.08, 0.065, 0.05], 5, veste)
		pl(o, Vector3(x + s * 0.23, 0.76, 0.11), Vector3(0.05, 0.08, 0.04), OSSO, 5, 3)
		o.tubo([Vector3(x + s * 0.1, 1.02, 0.05), Vector3(x + s * 0.11, 0.65, 0.06), Vector3(x + s * 0.09, 0.32, 0.03)], [0.1, 0.08, 0.06], 5, k(veste, 0.75))
		b(o, Vector3(x + s * 0.09, 0.25, 0.08), Vector3(0.1, 0.1, 0.23), SCURO, Vector3(35, 0, 0))


static func _orologio_fermo(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var g := r.randf_range(-4, 4)
	b(o, Vector3(0, 0.2, 0), Vector3(0.78, 0.4, 0.5), SCURO, Vector3(0, 0, g))
	b(o, Vector3(0, 1.0, 0), Vector3(0.58, 1.3, 0.4), LEGNO, Vector3(0, 0, g))
	b(o, Vector3(0, 1.0, 0.2), Vector3(0.36, 1.0, 0.03), NERO, Vector3(0, 0, g))
	lama(o, Vector3(0.0, 1.45, 0.23), Vector3(0.09, 0.8, 0.23), 0.02, ORO)      # il pendolo si e' fermato di lato
	ci(o, Vector3(0.09, 0.75, 0.22), 0.11, 0.11, 0.03, ORO, 9, Vector3(90, 0, 0))
	b(o, Vector3(0, 1.95, 0), Vector3(0.8, 0.72, 0.48), SCURO, Vector3(0, 0, g))
	ci(o, Vector3(0, 1.95, 0.24), 0.28, 0.28, 0.03, CERA, 12, Vector3(90, 0, 0))
	lama(o, Vector3(0, 1.95, 0.29), Vector3(0.0, 2.17, 0.29), 0.018, NERO)      # mezzanotte meno cinque, sempre
	lama(o, Vector3(0, 1.95, 0.29), Vector3(-0.09, 2.13, 0.29), 0.018, NERO)
	o.shard(Vector3(0, 2.25, 0), Vector3(0, 2.7, 0), 0.24, 0.12, SCURO, 0.2, 0.05, 0.0)


static func _ceppaia(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	ci(o, Vector3(0, 0, -0.1), 0.62, 0.42, 0.75, k(SCURO, 1.2), 8)
	ci(o, Vector3(0, 0.75, -0.1), 0.4, 0.38, 0.03, k(LEGNO, 1.25), 8)
	for i in 9:
		var a := TAU * i / 9.0 + r.randf_range(-0.2, 0.2)
		var l := r.randf_range(0.7, 1.1)
		o.tubo([Vector3(cos(a) * 0.35, 0.45, -0.1 + sin(a) * 0.3), Vector3(cos(a) * 0.65, 0.2, -0.1 + sin(a) * 0.42), Vector3(cos(a) * l, 0.02, -0.1 + sin(a) * 0.6)], [0.14, 0.09, 0.02], 5, k(SCURO, r.randf_range(0.8, 1.3)), 0.18)
	for i in 3:      # dita, non rami
		var x := r.randf_range(-0.3, 0.3)
		o.tubo([Vector3(x, 0.7, -0.2), Vector3(x * 1.4, 1.2, -0.25), Vector3(x * 1.8, 1.5, 0.05), Vector3(x * 1.7, 1.45, 0.3)], [0.07, 0.05, 0.035, 0.01], 5, SCURO, 0.2)


static func _banco_giudice(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.2, 0), Vector3(2.95, 0.4, 1.0), SCURO)
	b(o, Vector3(0, 0.95, 0.12), Vector3(2.6, 1.1, 0.45), LEGNO)
	for i in 4:
		b(o, Vector3(-0.96 + i * 0.64, 0.95, 0.36), Vector3(0.46, 0.75, 0.04), k(LEGNO, 0.65))
	b(o, Vector3(0, 1.54, 0.12), Vector3(2.8, 0.1, 0.62), k(LEGNO, 1.3))
	b(o, Vector3(0, 1.6, -0.4), Vector3(0.9, 2.2, 0.12), SCURO)
	b(o, Vector3(0.1, 1.62, 0.15), Vector3(0.4, 0.05, 0.3), CERA, Vector3(0, 12, 0))
	ci(o, Vector3(0.62, 1.64, 0.15), 0.06, 0.06, 0.2, SCURO, 7, Vector3(0, 0, 90))
	cero(o, Vector3(-0.8, 1.59, 0.1), 0.25)
	lama(o, Vector3(0, 2.65, -0.33), Vector3(0, 2.2, -0.33), 0.03, CORDA)
	teschio(o, Vector3(0, 2.0, -0.3), 0.3)
	luce(Vector3(-0.5, 2.0, 0.6))


# ------------------------------------------------------------------ caverne della melma
static func _stalagmiti(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	for i in 5:
		var a := TAU * i / 5.0 + r.randf()
		var d := 0.0 if i == 0 else r.randf_range(0.22, 0.36)
		var h := r.randf_range(1.3, 2.1) if i == 0 else r.randf_range(0.35, 1.0)
		var p := Vector3(cos(a) * d, 0, sin(a) * d)
		o.tubo([p, p + Vector3(0, h * 0.3, 0), p + Vector3(r.randf_range(-0.06, 0.06), h * 0.7, 0), p + Vector3(0, h, 0)], [0.32 if i == 0 else 0.2, 0.2 if i == 0 else 0.13, 0.11 if i == 0 else 0.07, 0.01], 7, k(Color(0.23, 0.25, 0.2), r.randf_range(0.8, 1.25)), 0.14)


static func _uova_melma(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	pl(o, Vector3(0, 0.04, 0), Vector3(0.48, 0.08, 0.45), Color(0.12, 0.2, 0.05), 10, 4)
	for i in 7:
		var a := TAU * i / 6.0
		var d := 0.0 if i == 6 else 0.29
		var s := r.randf_range(0.13, 0.22)
		var p := Vector3(cos(a) * d, s * 1.1, sin(a) * d)
		o.blob(p, Vector3(s, s * 1.3, s), MELMA, 8, 5, 0.0, 0.03)
		pl(o, p + Vector3(0.02, 0.0, 0.03), Vector3(s, s, s) * 0.5, Color(0.06, 0.09, 0.03), 6, 4)      # qualcosa, dentro
	luce(Vector3(0, 0.9, 0))


static func _funghi_luce(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	for i in 6:
		var a := TAU * i / 6.0 + r.randf() * 0.6
		var d := 0.08 if i == 0 else r.randf_range(0.2, 0.36)
		var h := r.randf_range(0.8, 1.2) if i == 0 else r.randf_range(0.2, 0.65)
		var p := Vector3(cos(a) * d, 0, sin(a) * d)
		var t := p + Vector3(r.randf_range(-0.1, 0.1), h, r.randf_range(-0.1, 0.1))
		o.tubo([p, (p + t) * 0.5 + Vector3(0.04, 0, 0), t], [0.07, 0.05, 0.05], 6, Color(0.45, 0.46, 0.34))
		var s := 0.33 if i == 0 else r.randf_range(0.13, 0.22)
		o.blob(t, Vector3(s, s * 0.45, s), Color(0.17, 0.42, 0.31, 0.84), 9, 5, 0.0, 0.04)
		pl(o, t - Vector3(0, s * 0.12, 0), Vector3(s * 0.8, s * 0.2, s * 0.8), Color(0.3, 0.34, 0.24), 8, 3)
	luce(Vector3(0, 1.4, 0))


static func _carcassa_sciolta(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	pl(o, Vector3(0, 0.05, 0), Vector3(0.95, 0.1, 0.48), Color(0.13, 0.22, 0.05), 11, 4)
	o.tubo([Vector3(-0.75, 0.2, 0), Vector3(-0.2, 0.42, -0.05), Vector3(0.4, 0.34, 0), Vector3(0.85, 0.12, 0.1)], [0.06, 0.08, 0.07, 0.03], 6, OSSO)
	for i in 6:
		var x := -0.45 + i * 0.17
		for s in [-1.0, 1.0]:
			if r.randf() < 0.85:
				o.tubo([Vector3(x, 0.4, -0.03), Vector3(x + 0.03, 0.42, s * 0.24), Vector3(x + 0.05, 0.08, s * 0.36)], [0.035, 0.035, 0.015], 4, k(OSSO, 0.9))
	teschio(o, Vector3(-0.85, 0.2, 0.05), 0.34)
	for i in 5:
		pl(o, Vector3(r.randf_range(-0.6, 0.6), 0.3, r.randf_range(-0.25, 0.25)), Vector3(0.16, 0.07, 0.12), MELMA, 7, 4)


static func _colonna_melma(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var c := Color(0.21, 0.23, 0.18)
	o.tubo([Vector3.ZERO, Vector3(0.03, 0.6, 0), Vector3(-0.03, 1.5, 0.02), Vector3(0.02, 2.4, 0), Vector3(0, 3.1, 0)], [0.48, 0.3, 0.2, 0.3, 0.5], 8, c, 0.14)
	for i in 6:
		var a := TAU * i / 6.0
		var h := r.randf_range(1.0, 2.7)
		o.tubo([Vector3(cos(a) * 0.34, h, sin(a) * 0.34), Vector3(cos(a) * 0.27, h - 0.5, sin(a) * 0.27), Vector3(cos(a) * 0.29, h - 0.9, sin(a) * 0.29)], [0.05, 0.08, 0.1], 5, Color(0.26, 0.52, 0.1, 0.78), 0.08)


# ------------------------------------------------------------------ trono di ghiaccio
static func _cristalli_ghiaccio(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	for i in 7:
		var a := TAU * i / 7.0 + r.randf() * 0.4
		var h := r.randf_range(1.2, 1.8) if i == 0 else r.randf_range(0.5, 1.1)
		var d := 0.05 if i == 0 else 0.2
		o.shard(Vector3(cos(a) * d, -0.05, sin(a) * d), Vector3(cos(a) * (d + h * 0.3), h, sin(a) * (d + h * 0.3)), 0.17, 0.15, Color(0.24, 0.55, 0.85, 0.8 if i % 2 == 0 else 0.9), 0.3, 0.05, 0.08)
	luce(Vector3(0, 1.4, 0))


static func _congelato(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	# il guerriero in piedi, a meta' di un gesto, e il ghiaccio che lo tiene da un lato e lo copre fino al petto
	var ferro := Color(0.2, 0.24, 0.3)
	for s in [-1.0, 1.0]:
		o.tubo([Vector3(s * 0.13, 0.1, 0), Vector3(s * 0.13, 0.9, 0)], [0.1, 0.12], 6, k(ferro, 0.8))
	pl(o, Vector3(0, 1.22, 0), Vector3(0.28, 0.36, 0.2), ferro)
	pl(o, Vector3(0, 1.73, 0.04), Vector3(0.16, 0.19, 0.17), Color(0.4, 0.46, 0.54))
	ci(o, Vector3(0, 1.77, 0.03), 0.19, 0.12, 0.17, ferro, 8)
	b(o, Vector3(0, 1.72, 0.2), Vector3(0.18, 0.04, 0.03), NERO)
	o.tubo([Vector3(0.27, 1.45, 0), Vector3(0.45, 1.65, 0.12), Vector3(0.38, 2.0, 0.2)], [0.09, 0.075, 0.06], 6, ferro)
	b(o, Vector3(0.38, 2.35, 0.2), Vector3(0.07, 0.8, 0.03), Color(0.45, 0.55, 0.65), Vector3(0, 0, r.randf_range(-20, 20)))
	o.tubo([Vector3(-0.27, 1.45, 0), Vector3(-0.38, 1.15, 0.1), Vector3(-0.2, 1.0, 0.28)], [0.09, 0.075, 0.06], 6, ferro)
	for i in 8:
		var a := TAU * i / 8.0
		var h := r.randf_range(0.6, 1.25) + (0.5 if i in [3, 4, 5] else 0.0)
		o.shard(Vector3(cos(a) * 0.34, -0.1, sin(a) * 0.3), Vector3(cos(a) * 0.3, h, sin(a) * 0.26), 0.2, 0.15, k(GHIACCIO, r.randf_range(0.8, 1.25)), 0.35, 0.06, 0.1)
	pl(o, Vector3(0, 1.98, 0), Vector3(0.17, 0.06, 0.17), Color(0.62, 0.69, 0.77), 7, 3)


static func _colonna_ghiaccio(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	for i in 5:
		var a := TAU * i / 5.0
		ci(o, Vector3(cos(a) * 0.16, 0, sin(a) * 0.16), 0.3, 0.16, r.randf_range(2.2, 3.3), k(GHIACCIO, r.randf_range(0.75, 1.3)), 5, Vector3(sin(a) * 4, r.randf() * 90, -cos(a) * 4))
	pl(o, Vector3(0, 0.05, 0), Vector3(0.55, 0.14, 0.52), Color(0.6, 0.67, 0.75), 9, 4)


static func _trono_ghiaccio(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	for i in 3:
		b(o, Vector3(0, 0.1 + i * 0.2, -0.1 - i * 0.12), Vector3(2.9 - i * 0.5, 0.2, 1.8 - i * 0.35), k(GHIACCIO, 0.7 + i * 0.12))
	b(o, Vector3(0, 0.95, -0.3), Vector3(1.1, 0.5, 0.9), GHIACCIO)
	for s in [-0.62, 0.62]:
		b(o, Vector3(s, 1.15, -0.25), Vector3(0.22, 0.9, 0.95), k(GHIACCIO, 1.15))
		teschio(o, Vector3(s, 1.72, 0.12), 0.3)
	for i in 9:
		var u := (i - 4) / 4.0
		o.shard(Vector3(u * 0.55, 0.9, -0.72), Vector3(u * 1.25, 3.3 - absf(u) * 1.3 + r.randf_range(-0.2, 0.2), -0.82), 0.2, 0.13, k(GHIACCIO, 0.8 + 0.6 * r.randf()), 0.3, 0.05, 0.05)
	b(o, Vector3(0, 1.24, -0.15), Vector3(0.95, 0.1, 0.8), Color(0.34, 0.31, 0.28))      # la pelle sul sedile
	luce(Vector3(0, 2.2, 0.6))


static func _lance_gelate(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	pl(o, Vector3(0, 0.05, 0), Vector3(0.48, 0.2, 0.45), Color(0.6, 0.67, 0.75), 9, 4)
	for i in 4:
		var a := TAU * i / 4.0 + r.randf()
		var t := Vector3(cos(a) * 0.45, r.randf_range(1.7, 2.3), sin(a) * 0.45)
		lama(o, Vector3(cos(a) * 0.12, 0, sin(a) * 0.12), t, 0.035, SCURO)
		o.shard(t, t * 1.16, 0.07, 0.02, Color(0.45, 0.55, 0.64), 0.3)
	b(o, Vector3(0.1, 1.2, 0.2), Vector3(0.55, 0.7, 0.03), Color(0.16, 0.2, 0.32), Vector3(8, 25, 12))


# ------------------------------------------------------------------ campanile caduto, torri
static func _campana_spezzata(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var br := Color(0.31, 0.25, 0.13)
	var t := Transform3D(Basis.from_euler(Vector3(0, 0.4, 1.15)), Vector3(0.45, 0.62, 0))
	var prof := [[0.86, 0.0], [0.72, 0.22], [0.58, 0.6], [0.5, 1.0], [0.36, 1.22], [0.1, 1.3]]
	for i in 12:
		if i in [4, 5]:
			continue      # la spaccatura
		for q in prof.size() - 1:
			var a0 := TAU * i / 12.0
			var a1 := TAU * (i + 1) / 12.0
			var p := func(a: float, w: Array) -> Vector3: return t * Vector3(cos(a) * float(w[0]), float(w[1]), sin(a) * float(w[0]))
			o.quad(p.call(a0, prof[q]), p.call(a1, prof[q]), p.call(a1, prof[q + 1]), p.call(a0, prof[q + 1]), k(br, (0.8 + 0.5 * r.randf()) * (1.35 if q == 0 else 1.0)))
	pl(o, Vector3(0.55, 0.22, 0.75), Vector3(0.2, 0.2, 0.2), FERRO)      # il batacchio
	lama(o, Vector3(0.55, 0.25, 0.75), Vector3(0.1, 0.5, 0.2), 0.06, FERRO)
	for i in 5:
		o.lastra(Transform3D(Basis.from_euler(Vector3(1.4, r.randf() * TAU, 0)), Vector3(r.randf_range(-0.8, 0.9), 0.08, r.randf_range(-0.8, 0.8))), [Vector2(-0.2, -0.1), Vector2(0.16, -0.16), Vector2(0.2, 0.12), Vector2(-0.05, 0.2)], 0.07, br)


static func _travi_crollate(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	for i in 4:
		var y := 0.14 + i * 0.2
		b(o, Vector3(r.randf_range(-0.1, 0.1), y, r.randf_range(-0.15, 0.15)), Vector3(r.randf_range(1.6, 2.2), 0.2, 0.22), k(LEGNO, r.randf_range(0.6, 1.1)), Vector3(0, r.randf_range(-32, 32), r.randf_range(-7, 7)))
	for i in 4:
		o.rock(Vector3(r.randf_range(-0.8, 0.8), 0.14, r.randf_range(-0.35, 0.35)), Vector3(0.42, 0.3, 0.36), k(PIETRA, r.randf_range(0.8, 1.2)), 0.1, 0.3, r.randf() * TAU)


static func _ingranaggio_rotto(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var t := Transform3D(Basis.from_euler(Vector3(-0.35, 0, 0)), Vector3(0, 0.78, -0.1))
	var br := Color(0.33, 0.25, 0.12)
	for i in 14:
		var a := TAU * i / 14.0
		if i in [2, 3]:
			continue
		o.box(t * Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a), sin(a), 0) * 0.68), Vector3(0.18, 0.33, 0.14), k(br, r.randf_range(0.7, 1.1)))
		o.box(t * Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a), sin(a), 0) * 0.85), Vector3(0.17, 0.13, 0.13), br)
	for i in 3:
		o.box(t * Transform3D(Basis(Vector3.BACK, PI * i / 3.0), Vector3.ZERO), Vector3(1.3, 0.1, 0.09), k(br, 0.75))
	o.cyl(t * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -0.1)), 0.15, 0.15, 0.26, 8, FERRO)


static func _corda_campana(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	for y in 4:
		var pts: Array = []
		var rr: Array = []
		for i in 11:
			var a := TAU * i / 10.0 + y
			pts.append(Vector3(cos(a) * (0.36 - y * 0.03), 0.06 + y * 0.1, sin(a) * (0.36 - y * 0.03)))
			rr.append(0.055)
		o.tubo(pts, rr, 5, k(CORDA, r.randf_range(0.8, 1.1)), 0.05, false)
	o.tubo([Vector3(0.3, 0.4, 0), Vector3(0.45, 0.2, 0.25), Vector3(0.35, 0.05, 0.5)], [0.05, 0.05, 0.04], 5, CORDA)


static func _rastrelliera_frecce(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	for x in [-0.9, 0.9]:
		b(o, Vector3(x, 0.7, -0.2), Vector3(0.12, 1.4, 0.3), SCURO)
	for y in [0.3, 0.95]:
		b(o, Vector3(0, y, -0.2), Vector3(1.8, 0.1, 0.34), LEGNO)
	for i in 13:
		var x := -0.76 + i * 0.127
		lama(o, Vector3(x, 0.3, -0.12), Vector3(x + r.randf_range(-0.05, 0.05), 1.5, -0.22), 0.02, CORDA)
		b(o, Vector3(x, 1.45, -0.22), Vector3(0.09, 0.2, 0.02), TELA if i % 3 else ROSSO)
	for s in [-0.45, 0.45]:      # due archi appesi
		o.tubo([Vector3(s - 0.3, 0.4, 0.05), Vector3(s, 0.62, 0.12), Vector3(s + 0.3, 0.4, 0.05)], [0.02, 0.04, 0.02], 5, LEGNO)


static func _scala_legno(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	for x in [-0.28, 0.28]:
		b(o, Vector3(x, 1.5, -0.15), Vector3(0.09, 3.2, 0.09), LEGNO, Vector3(-11, 0, 0))
	for i in 8:
		var y := 0.25 + i * 0.37
		b(o, Vector3(0, y, 0.09 - (y - 0.3) * 0.194), Vector3(0.56, 0.07, 0.07), k(LEGNO, 1.2))


# ------------------------------------------------------------------ cripta del Signore
static func _specchio_signore(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 1.4, -0.32), Vector3(1.5, 2.5, 0.12), NERO)
	b(o, Vector3(0, 1.4, -0.25), Vector3(1.16, 2.1, 0.03), Color(0.09, 0.1, 0.13))
	pl(o, Vector3(0, 1.75, -0.23), Vector3(0.17, 0.22, 0.02), Color(0.16, 0.17, 0.2, 0.93), 8, 5)      # dentro c'e' gia' qualcuno
	pl(o, Vector3(0, 1.05, -0.23), Vector3(0.34, 0.55, 0.02), Color(0.13, 0.13, 0.17, 0.94), 8, 5)
	for x in [-0.68, 0.68]:
		ci(o, Vector3(x, 0.15, -0.24), 0.08, 0.08, 2.5, ORO, 7)
	for y in [0.2, 2.62]:
		b(o, Vector3(0, y, -0.24), Vector3(1.5, 0.15, 0.17), ORO)
	teschio(o, Vector3(0, 2.8, -0.2), 0.3)
	for i in 4:
		var a := r.randf() * TAU
		o.tubo([Vector3(0.2, 1.9, -0.215), Vector3(0.2 + cos(a) * 0.4, 1.9 + sin(a) * 0.5, -0.215)], [0.012, 0.004], 3, Color(0.4, 0.42, 0.46))
	b(o, Vector3(0, 0.06, -0.05), Vector3(1.7, 0.12, 0.7), Color(0.08, 0.07, 0.08))


static func _trono_nero(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	var n := Color(0.085, 0.075, 0.09)
	for i in 3:
		b(o, Vector3(0, 0.1 + i * 0.2, -0.05 - i * 0.12), Vector3(2.95 - i * 0.5, 0.2, 1.9 - i * 0.35), k(n, 1.0 + i * 0.25))
		b(o, Vector3(0, 0.2 + i * 0.2, 0.9 - i * 0.295), Vector3(2.95 - i * 0.5, 0.03, 0.04), ORO)
	b(o, Vector3(0, 0.98, -0.3), Vector3(1.0, 0.45, 0.85), n)
	b(o, Vector3(0, 1.24, -0.25), Vector3(0.84, 0.1, 0.75), ROSSO)
	b(o, Vector3(0, 2.0, -0.74), Vector3(1.05, 2.2, 0.16), n)
	b(o, Vector3(0, 1.95, -0.65), Vector3(0.75, 1.5, 0.05), ROSSO)
	for s in [-1.0, 1.0]:
		b(o, Vector3(s * 0.6, 1.3, -0.3), Vector3(0.2, 0.7, 0.95), k(n, 1.3))
		pl(o, Vector3(s * 0.6, 1.7, 0.12), Vector3(0.13, 0.12, 0.16), ORO)
		o.shard(Vector3(s * 0.5, 2.9, -0.74), Vector3(s * 0.72, 3.8, -0.74), 0.15, 0.1, ORO, 0.3)
	ci(o, Vector3(0, 3.1, -0.72), 0.36, 0.36, 0.08, CERA, 12, Vector3(90, 0, 0))      # sopra la testa, un quadrante senza lancette
	luce(Vector3(0, 2.2, 0.8))


static func _orologi_debito(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.72, 0), Vector3(1.9, 0.1, 0.8), Color(0.1, 0.075, 0.075))
	for x in [-0.82, 0.82]:
		b(o, Vector3(x, 0.35, 0), Vector3(0.14, 0.7, 0.65), Color(0.08, 0.06, 0.06))
	b(o, Vector3(0, 0.6, 0.41), Vector3(1.7, 0.24, 0.03), ROSSO)
	for i in 8:
		var s := r.randf_range(0.1, 0.19)
		var p := Vector3(-0.78 + i * 0.22, 0.77 + s, r.randf_range(-0.24, 0.2))
		ci(o, p - Vector3(0, 0, 0.05), s * 1.15, s * 1.15, 0.1, ORO, 10, Vector3(90, 0, 0))
		ci(o, p + Vector3(0, 0, 0.05), s, s, 0.012, CERA, 10, Vector3(90, 0, 0))
		var a := r.randf() * TAU
		lama(o, p + Vector3(0, 0, 0.07), p + Vector3(cos(a) * s * 0.8, sin(a) * s * 0.8, 0.07), 0.013, NERO)


static func _libro_debiti(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.1, 0), Vector3(0.8, 0.2, 0.7), Color(0.09, 0.08, 0.09))
	ci(o, Vector3(0, 0.2, 0), 0.2, 0.14, 0.85, Color(0.11, 0.1, 0.12), 6)
	b(o, Vector3(0, 1.12, 0), Vector3(0.95, 0.08, 0.65), ORO, Vector3(24, 0, 0))
	for s in [-1.0, 1.0]:
		b(o, Vector3(s * 0.22, 1.22, 0), Vector3(0.42, 0.09, 0.54), CERA, Vector3(24, 0, s * 6))
		for i in 6:
			b(o, Vector3(s * 0.22, 1.315 - i * 0.032, -0.19 + i * 0.075), Vector3(0.3 - (i % 3) * 0.05, 0.012, 0.02), ROSSO if i == 5 and s > 0 else NERO, Vector3(24, 0, s * 6))
	cero(o, Vector3(-0.42, 1.25, -0.22), 0.2)
	cero(o, Vector3(0.42, 1.25, -0.22), 0.13)
	luce(Vector3(0, 1.9, 0.2))


static func _bara_signore(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var n := Color(0.1, 0.065, 0.065)
	b(o, Vector3(0, 0.09, 0), Vector3(2.7, 0.18, 0.95), Color(0.1, 0.09, 0.1))
	b(o, Vector3(0, 0.42, 0), Vector3(2.4, 0.5, 0.78), n)
	for y in [0.2, 0.66]:
		b(o, Vector3(0, y, 0), Vector3(2.46, 0.05, 0.84), ORO)
	b(o, Vector3(0, 0.68, 0), Vector3(2.2, 0.05, 0.6), ROSSO)
	pl(o, Vector3(-0.85, 0.74, 0), Vector3(0.24, 0.09, 0.24), k(ROSSO, 1.4))
	if r.randf() < 0.5:      # aperta e vuota: chi c'era si e' alzato
		b(o, Vector3(0.1, 0.98, -0.42), Vector3(2.4, 0.75, 0.1), n, Vector3(-14, 0, 0))
		b(o, Vector3(0.1, 0.98, -0.36), Vector3(2.1, 0.55, 0.03), ROSSO, Vector3(-14, 0, 0))
	else:
		b(o, Vector3(0, 0.8, 0), Vector3(2.4, 0.14, 0.78), k(n, 1.4))
		b(o, Vector3(-0.2, 0.88, 0), Vector3(1.1, 0.03, 0.07), ORO)
		b(o, Vector3(-0.45, 0.88, 0), Vector3(0.07, 0.03, 0.4), ORO)


# ------------------------------------------------------------------ Sanatorio di Vetro
static func _letto_ferro(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var f := Color(0.4, 0.42, 0.4)
	for x in [-0.95, 0.95]:
		for z in [-0.38, 0.38]:
			ci(o, Vector3(x, 0, z), 0.035, 0.035, 1.05 if x < 0 else 0.8, f, 6)
		for i in 4:
			ci(o, Vector3(x, 0.3, -0.24 + i * 0.16), 0.018, 0.018, 0.6 if x < 0 else 0.4, f, 5)
		b(o, Vector3(x, 1.02 if x < 0 else 0.76, 0), Vector3(0.05, 0.05, 0.8), f)
	b(o, Vector3(0, 0.45, 0), Vector3(1.86, 0.16, 0.76), k(TELA, 1.1))
	b(o, Vector3(0.25, 0.55, 0), Vector3(1.3, 0.06, 0.8), Color(0.36, 0.42, 0.41), Vector3(0, r.randf_range(-3, 3), 0))
	pl(o, Vector3(-0.68, 0.6, 0), Vector3(0.2, 0.09, 0.28), Color(0.56, 0.55, 0.5))
	if r.randf() < 0.6:      # le cinghie sono ancora allacciate
		for x in [-0.25, 0.45]:
			b(o, Vector3(x, 0.6, 0), Vector3(0.1, 0.03, 0.84), Color(0.2, 0.11, 0.07))
	else:
		pl(o, Vector3(0.1, 0.585, 0.05), Vector3(0.3, 0.012, 0.22), Color(0.24, 0.05, 0.045), 9, 3)


static func _tavolo_operatorio(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	ci(o, Vector3.ZERO, 0.42, 0.3, 0.1, FERRO, 9)
	ci(o, Vector3(0, 0.1, 0), 0.12, 0.12, 0.65, Color(0.42, 0.45, 0.45), 8)
	b(o, Vector3(0.1, 0.82, 0), Vector3(1.5, 0.12, 0.66), Color(0.5, 0.53, 0.52))
	b(o, Vector3(-0.8, 0.9, 0), Vector3(0.4, 0.1, 0.42), Color(0.5, 0.53, 0.52), Vector3(0, 0, 18))
	pl(o, Vector3(0.15, 0.885, 0.05), Vector3(0.36, 0.012, 0.2), Color(0.26, 0.035, 0.035), 9, 3)
	for x in [-0.4, 0.55]:
		b(o, Vector3(x, 0.89, 0), Vector3(0.09, 0.03, 0.7), Color(0.2, 0.11, 0.07))
	o.tubo([Vector3(0.8, 0, -0.4), Vector3(0.8, 2.0, -0.42), Vector3(0.4, 2.35, -0.1), Vector3(0.1, 2.2, 0)], [0.04, 0.035, 0.03, 0.03], 6, FERRO)
	ci(o, Vector3(0.1, 2.05, 0), 0.3, 0.1, 0.16, Color(0.36, 0.4, 0.4), 10)
	ci(o, Vector3(0.1, 2.02, 0), 0.24, 0.24, 0.03, Color(0.75, 0.95, 0.9, 0.3), 10)
	luce(Vector3(0.1, 1.8, 0.3))


static func _armadio_vetri(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 1.05, -0.36), Vector3(1.9, 2.1, 0.1), Color(0.4, 0.43, 0.41))
	for x in [-0.95, 0.0, 0.95]:
		b(o, Vector3(x, 1.05, -0.08), Vector3(0.06, 2.1, 0.6), Color(0.42, 0.45, 0.43))
	for y in 5:
		b(o, Vector3(0, 0.04 + y * 0.51, -0.08), Vector3(1.9, 0.05, 0.6), Color(0.42, 0.45, 0.43))
	for y in 4:
		for i in 6:
			if r.randf() < 0.8:
				var h := r.randf_range(0.2, 0.36)
				var c := [Color(0.35, 0.55, 0.28, 0.82), Color(0.55, 0.42, 0.18, 0.84), Color(0.45, 0.6, 0.6, 0.86)][r.randi() % 3] as Color
				var p := Vector3(-0.76 + i * 0.305, 0.07 + y * 0.51, 0.02)
				ci(o, p, 0.1, 0.1, h, c, 8)
				ci(o, p + Vector3(0, h, 0), 0.11, 0.11, 0.04, SCURO, 8)
				if r.randf() < 0.6:
					pl(o, p + Vector3(0, h * 0.5, 0.085), Vector3(0.05, 0.07, 0.03), Color(0.5, 0.36, 0.3), 6, 4)


static func _paravento(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	for i in 3:
		var g := 24.0 if i % 2 == 0 else -24.0
		var t := Transform3D(Basis(Vector3.UP, g * PI / 180.0), Vector3(-0.62 + i * 0.62, 0, 0))
		o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.95, 0)), Vector3(0.62, 1.4, 0.03), k(Color(0.5, 0.52, 0.47), r.randf_range(0.85, 1.0)))
		for x in [-0.32, 0.32]:
			o.box(t * Transform3D(Basis.IDENTITY, Vector3(x, 0.88, 0)), Vector3(0.05, 1.76, 0.05), FERRO)
		o.box(t * Transform3D(Basis.IDENTITY, Vector3(0, 1.7, 0)), Vector3(0.64, 0.05, 0.05), FERRO)
		if i == 1:      # la mano di qualcuno, cinque dita
			for q in 5:
				o.box(t * Transform3D(Basis(Vector3.BACK, (q - 2) * 0.2), Vector3((q - 2) * 0.045, 1.1, 0.02)), Vector3(0.03, 0.2, 0.012), Color(0.25, 0.05, 0.045))


static func _poltrona_cinghie(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	var p := Color(0.21, 0.13, 0.085)
	b(o, Vector3(0, 0.25, 0), Vector3(0.6, 0.5, 0.6), FERRO)
	b(o, Vector3(0, 0.55, 0.02), Vector3(0.72, 0.14, 0.74), p)
	b(o, Vector3(0, 1.1, -0.33), Vector3(0.7, 1.05, 0.14), p, Vector3(-10, 0, 0))
	pl(o, Vector3(0, 1.72, -0.42), Vector3(0.2, 0.14, 0.09), k(p, 1.3))
	for s in [-0.42, 0.42]:
		b(o, Vector3(s, 0.82, 0.02), Vector3(0.13, 0.08, 0.72), k(p, 1.2))
		b(o, Vector3(s, 0.86, 0.2), Vector3(0.18, 0.05, 0.08), TELA)
		b(o, Vector3(s, 0.68, 0.3), Vector3(0.05, 0.28, 0.05), FERRO)
	b(o, Vector3(0, 1.3, -0.24), Vector3(0.76, 0.08, 0.04), TELA, Vector3(-10, 0, 0))
	o.tubo([Vector3(-0.4, 1.95, -0.4), Vector3(0, 2.12, -0.35), Vector3(0.4, 1.95, -0.4)], [0.025, 0.03, 0.025], 5, k(FERRO, 2.0))      # il cerchio per la testa


# ------------------------------------------------------------------ case: i mobili di tutti
static func _camino(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	for s in [-0.78, 0.78]:
		for y in 4:
			o.rock(Vector3(s, 0.17 + y * 0.32, 0), Vector3(0.52, 0.4, 0.92), k(PIETRA, r.randf_range(0.75, 1.2)), 0.08, 0.12, 0.0)
	b(o, Vector3(0, 0.6, -0.32), Vector3(1.2, 1.2, 0.2), Color(0.05, 0.04, 0.04))
	b(o, Vector3(0, 0.05, 0.1), Vector3(1.6, 0.1, 0.95), k(PIETRA, 0.8))
	b(o, Vector3(0, 1.4, 0.04), Vector3(2.05, 0.18, 1.0), LEGNO)
	o.cyl(Transform3D(Basis.from_scale(Vector3(1, 1, 0.55)), Vector3(0, 1.5, -0.12)), 1.0, 0.45, 1.3, 4, k(PIETRA, 0.9))
	for i in 3:
		ci(o, Vector3(-0.35, 0.16 + (i / 2) * 0.13, -0.05 + (i % 2) * 0.17), 0.07, 0.07, 0.7, SCURO, 6, Vector3(0, r.randf_range(-12, 12), -90))
	fiamma(o, Vector3(-0.1, 0.2, 0.04), 0.75, Color(1.0, 0.48, 0.14, 0.2))
	fiamma(o, Vector3(0.15, 0.2, 0.04), 0.5, Color(1.0, 0.66, 0.26, 0.15))
	pl(o, Vector3(0.32, 0.62, 0.05), Vector3(0.19, 0.17, 0.19), FERRO)      # il paiolo alla catena
	lama(o, Vector3(0.32, 1.35, 0.05), Vector3(0.32, 0.78, 0.05), 0.02, FERRO)
	for i in 3:
		ci(o, Vector3(-0.7 + i * 0.35, 1.49, 0.25), 0.07, 0.08, r.randf_range(0.12, 0.24), [RUGGINE, TELA, Color(0.16, 0.2, 0.2)][i], 7)
	luce(Vector3(0, 0.9, 0.9))


static func _letto_casa(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	for x in [-0.95, 0.95]:
		b(o, Vector3(x, 0.5 if x < 0 else 0.36, 0), Vector3(0.1, 1.0 if x < 0 else 0.72, 0.92), LEGNO)
	b(o, Vector3(0, 0.3, 0), Vector3(1.85, 0.16, 0.84), SCURO)
	b(o, Vector3(0, 0.45, 0), Vector3(1.8, 0.2, 0.8), k(TELA, 1.05))
	pl(o, Vector3(-0.68, 0.62, 0), Vector3(0.19, 0.1, 0.32), Color(0.56, 0.52, 0.44))
	var cc := [Color(0.3, 0.12, 0.09), Color(0.13, 0.18, 0.24), Color(0.27, 0.22, 0.1)]      # la coperta di toppe
	for i in 5:
		for j in 3:
			b(o, Vector3(-0.28 + i * 0.27, 0.575 + r.randf() * 0.02, -0.29 + j * 0.29), Vector3(0.27, 0.06, 0.29), k(cc[(i + j * 2 + r.randi() % 2) % 3], r.randf_range(0.8, 1.2)))


static func _credenza(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.45, 0), Vector3(1.9, 0.9, 0.7), LEGNO)
	for s in [-0.46, 0.46]:
		b(o, Vector3(s, 0.45, 0.36), Vector3(0.76, 0.66, 0.04), k(LEGNO, 1.25))
		pl(o, Vector3(s * 0.3, 0.5, 0.4), Vector3(0.04, 0.04, 0.03), FERRO, 6, 3)
	b(o, Vector3(0, 0.93, 0.02), Vector3(2.0, 0.07, 0.78), k(LEGNO, 1.4))
	b(o, Vector3(0, 1.4, -0.3), Vector3(1.86, 0.95, 0.08), SCURO)
	for y in [1.3, 1.72]:
		b(o, Vector3(0, y, -0.16), Vector3(1.86, 0.05, 0.36), LEGNO)
	for i in 8:
		var p := Vector3(-0.8 + (i % 4) * 0.5 + r.randf_range(-0.08, 0.08), [0.97, 1.33][i / 4], -0.12)
		match r.randi() % 3:
			0: ci(o, p, 0.1, 0.08, 0.24, RUGGINE, 8)
			1: ci(o, p + Vector3(0, 0.13, -0.04), 0.14, 0.14, 0.03, k(TELA, 1.1), 10, Vector3(76, 0, 0))
			2: ci(o, p, 0.07, 0.05, 0.28, Color(0.14, 0.2, 0.15), 7)


static func _tavolo_casa(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	for i in 4:
		b(o, Vector3(0, 0.76, -0.33 + i * 0.22), Vector3(1.9 + r.randf_range(-0.06, 0.06), 0.08, 0.205), k(LEGNO, r.randf_range(1.0, 1.35)))
	for x in [-0.78, 0.78]:
		b(o, Vector3(x, 0.36, -0.26), Vector3(0.1, 0.74, 0.1), SCURO, Vector3(8, 0, 0))
		b(o, Vector3(x, 0.36, 0.26), Vector3(0.1, 0.74, 0.1), SCURO, Vector3(-8, 0, 0))
	for x in [-0.55, 0.5]:
		ci(o, Vector3(x, 0.8, 0.12), 0.1, 0.17, 0.05, k(TELA, 0.95), 9)
		b(o, Vector3(x + 0.25, 0.81, 0.12), Vector3(0.03, 0.02, 0.24), k(FERRO, 2.0))
	pl(o, Vector3(-0.08, 0.89, -0.12), Vector3(0.2, 0.1, 0.13), Color(0.4, 0.24, 0.1))      # il pane, gia' cominciato
	b(o, Vector3(0.1, 0.88, -0.12), Vector3(0.03, 0.15, 0.2), Color(0.62, 0.5, 0.32))
	ci(o, Vector3(0.62, 0.8, -0.2), 0.09, 0.07, 0.26, RUGGINE, 8)
	cero(o, Vector3(-0.3, 0.8, 0.2), 0.14)


static func _sedia_casa(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.44, 0), Vector3(0.48, 0.07, 0.46), Color(0.42, 0.33, 0.17))
	for x in [-0.21, 0.21]:
		b(o, Vector3(x, 0.55, -0.21), Vector3(0.06, 1.1, 0.06), LEGNO, Vector3(-4, 0, 0))
		b(o, Vector3(x, 0.21, 0.19), Vector3(0.06, 0.42, 0.06), LEGNO)
	for y in [0.72, 0.95]:
		b(o, Vector3(0, y, -0.23), Vector3(0.42, 0.1, 0.04), k(LEGNO, 1.2))


static func _lume_casa(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.32, 0), Vector3(0.5, 0.64, 0.5), LEGNO)
	b(o, Vector3(0, 0.66, 0), Vector3(0.58, 0.05, 0.58), k(LEGNO, 1.3))
	ci(o, Vector3(0, 0.69, 0), 0.12, 0.06, 0.12, ORO, 8)
	ci(o, Vector3(0, 0.81, 0), 0.1, 0.05, 0.28, Color(1.0, 0.74, 0.38, 0.4), 8)
	luce(Vector3(0, 1.4, 0))


# ------------------------------------------------------------------ case: chi ci abita
static func _telaio(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	for x in [-0.88, 0.88]:
		for z in [-0.36, 0.36]:
			b(o, Vector3(x, 0.85, z), Vector3(0.1, 1.7, 0.1), LEGNO)
		b(o, Vector3(x, 1.7, 0), Vector3(0.1, 0.1, 0.86), LEGNO)
	for q in [Vector2(0.8, 0.38), Vector2(1.65, -0.34), Vector2(0.75, -0.34)]:
		ci(o, Vector3(-0.85, q.x, q.y), 0.07, 0.07, 1.7, k(LEGNO, 1.25), 7, Vector3(0, 0, -90))
	for i in 22:
		b(o, Vector3(-0.72 + i * 0.068, 0.82, 0.02), Vector3(0.018, 0.012, 0.72), TELA)
	for i in 5:
		b(o, Vector3(0, 0.835, 0.32 - i * 0.075), Vector3(1.5, 0.02, 0.07), [ROSSO, k(TELA, 0.9), Color(0.13, 0.17, 0.28)][i % 3])
	b(o, Vector3(0, 1.15, -0.02), Vector3(1.6, 0.35, 0.05), SCURO)


static func _madia_pane(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.62, 0), Vector3(1.8, 0.4, 0.75), LEGNO)
	for x in [-0.75, 0.75]:
		b(o, Vector3(x, 0.22, 0), Vector3(0.12, 0.44, 0.6), SCURO)
	b(o, Vector3(0, 0.83, 0), Vector3(1.66, 0.03, 0.62), Color(0.56, 0.52, 0.44))
	for i in 6:
		pl(o, Vector3(-0.62 + (i % 3) * 0.55 + r.randf_range(-0.06, 0.06), 0.92, -0.15 + (i / 3) * 0.32), Vector3(0.2, 0.11, 0.13), k(Color(0.42, 0.25, 0.1), r.randf_range(0.8, 1.2)))
	b(o, Vector3(0.75, 1.1, -0.3), Vector3(0.3, 0.03, 0.45), LEGNO, Vector3(80, 0, 0))      # la pala del forno
	lama(o, Vector3(0.75, 1.3, -0.33), Vector3(0.75, 2.2, -0.4), 0.03, LEGNO)


static func _reti_pesca(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	for x in [-0.9, 0.9]:
		b(o, Vector3(x, 1.0, -0.25), Vector3(0.09, 2.0, 0.09), LEGNO, Vector3(0, 0, r.randf_range(-3, 3)))
	b(o, Vector3(0, 1.95, -0.25), Vector3(2.0, 0.08, 0.08), LEGNO)
	for i in 9:      # la rete che pende
		var x := -0.8 + i * 0.2
		for s in [-1.0, 1.0]:
			o.tubo([Vector3(x, 1.9, -0.18), Vector3(x + s * 0.2, 1.2, -0.08), Vector3(x, 0.55, 0.1), Vector3(x + s * 0.12, 0.15, 0.3)], [0.012, 0.012, 0.014, 0.014], 3, k(CORDA, 0.75), 0.0, false)
	for i in 4:
		var p := Vector3(-0.6 + i * 0.4, 1.6, 0.0)
		pl(o, p, Vector3(0.07, 0.22, 0.04), Color(0.36, 0.38, 0.36))
		o.tri(p + Vector3(0, 0.18, 0), p + Vector3(-0.09, 0.32, 0), p + Vector3(0.09, 0.32, 0), Color(0.3, 0.32, 0.3))
	ci(o, Vector3(0.6, 0, 0.28), 0.17, 0.2, 0.3, CORDA, 8)


static func _pelle_tesa(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	for x in [-0.85, 0.85]:
		b(o, Vector3(x, 0.95, -0.25), Vector3(0.09, 1.9, 0.09), LEGNO)
	for y in [0.2, 1.85]:
		b(o, Vector3(0, y, -0.25), Vector3(1.85, 0.09, 0.09), LEGNO)
	var pelo := [Color(0.27, 0.16, 0.09), Color(0.2, 0.19, 0.18)][r.randi() % 2] as Color
	var bordo := [Vector2(-0.2, 0.75), Vector2(-0.62, 0.62), Vector2(-0.4, 0.2), Vector2(-0.45, -0.25), Vector2(-0.66, -0.66), Vector2(-0.15, -0.5), Vector2(0.15, -0.5), Vector2(0.66, -0.66), Vector2(0.45, -0.25), Vector2(0.4, 0.2), Vector2(0.62, 0.62), Vector2(0.2, 0.75)]
	o.lastra(Transform3D(Basis.IDENTITY, Vector3(0, 1.02, -0.2)), bordo, 0.04, pelo)
	for i in [1, 4, 7, 10]:
		var q: Vector2 = bordo[i]
		lama(o, Vector3(q.x, 1.02 + q.y, -0.2), Vector3(signf(q.x) * 0.85, 1.02 + signf(q.y) * 0.8, -0.24), 0.015, CORDA)
	for s in [-1.0, 1.0]:      # il palco di corna posato a terra
		o.tubo([Vector3(s * 0.05, 0.1, 0.2), Vector3(s * 0.3, 0.3, 0.25), Vector3(s * 0.42, 0.62, 0.2)], [0.045, 0.035, 0.01], 5, OSSO)
		o.tubo([Vector3(s * 0.3, 0.3, 0.25), Vector3(s * 0.5, 0.36, 0.34)], [0.03, 0.008], 4, OSSO)
	teschio(o, Vector3(0, 0.12, 0.22), 0.2)


static func _banco_erbe(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.78, 0), Vector3(1.9, 0.08, 0.72), LEGNO)
	for x in [-0.8, 0.8]:
		b(o, Vector3(x, 0.38, 0), Vector3(0.1, 0.76, 0.6), SCURO)
	b(o, Vector3(0, 1.95, -0.25), Vector3(1.95, 0.07, 0.07), LEGNO)
	for x in [-0.92, 0.92]:
		b(o, Vector3(x, 1.35, -0.3), Vector3(0.07, 1.2, 0.07), LEGNO)
	for i in 7:      # mazzi a testa in giu'
		var x := -0.78 + i * 0.26
		var c := [Color(0.18, 0.25, 0.1), Color(0.3, 0.2, 0.28), Color(0.38, 0.3, 0.12)][r.randi() % 3] as Color
		ci(o, Vector3(x, 1.45, -0.24), 0.13, 0.03, 0.48, c, 6)
	ci(o, Vector3(-0.55, 0.82, 0.05), 0.1, 0.17, 0.16, PIETRA, 9)      # mortaio
	lama(o, Vector3(-0.55, 0.9, 0.05), Vector3(-0.38, 1.16, 0.1), 0.03, PIETRA)
	pl(o, Vector3(0.1, 0.95, 0), Vector3(0.13, 0.14, 0.13), Color(0.2, 0.45, 0.2, 0.85))
	ci(o, Vector3(0.1, 1.05, 0), 0.04, 0.05, 0.16, Color(0.4, 0.5, 0.45), 7)
	for i in 3:
		ci(o, Vector3(0.45 + i * 0.18, 0.82, 0.05), 0.06, 0.05, 0.2, [RUGGINE, VERDE, SCURO][i], 7)


static func _quadrante(o: W3DBuilder, p: Vector3, s: float, ora: float) -> void:
	ci(o, p, s * 1.18, s * 1.18, 0.07, ORO, 11, Vector3(90, 0, 0))
	ci(o, p + Vector3(0, 0, 0.07), s, s, 0.012, CERA, 11, Vector3(90, 0, 0))
	for q in [[ora, 0.55], [ora * 12.0, 0.85]]:
		lama(o, p + Vector3(0, 0, 0.09), p + Vector3(sin(q[0]) * s * q[1], cos(q[0]) * s * q[1], 0.09), 0.014, NERO)


static func _banco_orologiaio(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.8, 0), Vector3(1.9, 0.09, 0.75), LEGNO)
	b(o, Vector3(0, 0.4, -0.05), Vector3(1.7, 0.75, 0.55), SCURO)
	b(o, Vector3(0, 1.6, -0.38), Vector3(1.9, 1.4, 0.06), k(LEGNO, 0.7))
	for i in 6:
		_quadrante(o, Vector3(-0.68 + (i % 3) * 0.68, 1.35 + (i / 3) * 0.52, -0.34), r.randf_range(0.14, 0.22), 0.4)      # segnano tutti la stessa ora
	for i in 5:
		ci(o, Vector3(-0.6 + i * 0.3, 0.85, r.randf_range(-0.05, 0.25)), 0.07, 0.07, 0.03, ORO, 8)
	cero(o, Vector3(0.8, 0.85, 0.1), 0.25)


static func _banco_falegname(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.8, 0), Vector3(1.95, 0.14, 0.75), k(LEGNO, 1.2))
	for x in [-0.8, 0.8]:
		b(o, Vector3(x, 0.37, 0), Vector3(0.16, 0.74, 0.6), LEGNO)
	b(o, Vector3(-0.3, 0.92, 0.05), Vector3(1.2, 0.05, 0.24), Color(0.44, 0.32, 0.19), Vector3(0, 6, 0))
	b(o, Vector3(-0.1, 1.0, 0.05), Vector3(0.36, 0.13, 0.12), SCURO, Vector3(0, 6, 0))      # la pialla
	b(o, Vector3(0.65, 0.9, 0.05), Vector3(0.6, 0.02, 0.17), k(FERRO, 2.3), Vector3(0, 28, 0))      # la sega
	for i in 9:
		pl(o, Vector3(r.randf_range(-0.8, 0.8), 0.03, r.randf_range(0.1, 0.48)), Vector3(0.09, 0.03, 0.06), Color(0.46, 0.34, 0.2), 5, 3)
	for i in 4:
		b(o, Vector3(-0.75 + i * 0.12, 1.1, -0.36), Vector3(0.09, 2.2, 0.05), k(LEGNO, r.randf_range(0.9, 1.4)), Vector3(-4, 0, r.randf_range(-3, 3)))


static func _attrezzi_miniera(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 1.2, -0.36), Vector3(1.9, 0.12, 0.1), LEGNO)
	for x in [-0.65, -0.1]:
		lama(o, Vector3(x, 0.1, -0.1), Vector3(x + 0.08, 1.4, -0.3), 0.035, LEGNO)
		o.tubo([Vector3(x - 0.3, 1.2, -0.25), Vector3(x + 0.08, 1.42, -0.28), Vector3(x + 0.46, 1.2, -0.25)], [0.01, 0.05, 0.01], 5, k(FERRO, 1.7))
	for i in 7:
		o.rock(Vector3(0.6 + r.randf_range(-0.28, 0.28), 0.14 + r.randf() * 0.18, r.randf_range(-0.2, 0.25)), Vector3(0.3, 0.26, 0.28), k(PIETRA, 0.6) if i % 3 else Color(0.35, 0.25, 0.1), 0.1, 0.3, r.randf() * TAU)
	pl(o, Vector3(0.45, 1.32, -0.3), Vector3(0.2, 0.15, 0.18), RUGGINE)      # l'elmetto col mozzicone di candela
	cero(o, Vector3(0.45, 1.44, -0.22), 0.09)


static func _culla(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	for x in [-0.36, 0.36]:
		o.tubo([Vector3(x, 0.16, -0.34), Vector3(x, 0.05, 0), Vector3(x, 0.16, 0.34)], [0.04, 0.045, 0.04], 5, SCURO)
		b(o, Vector3(x, 0.45, 0), Vector3(0.07, 0.6 if x > 0 else 0.85, 0.5), LEGNO)
	for z in [-0.25, 0.25]:
		b(o, Vector3(0, 0.38, z), Vector3(0.74, 0.34, 0.05), k(LEGNO, 1.15), Vector3(signf(z) * 10, 0, 0))
	pl(o, Vector3(0.04, 0.45, 0), Vector3(0.3, 0.12, 0.2), k(TELA, 1.1))
	pl(o, Vector3(-0.22, 0.54, 0), Vector3(0.09, 0.09, 0.09), Color(0.55, 0.42, 0.33))


static func _bare_nuove(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var l := Color(0.38, 0.27, 0.16)
	var c := [Vector2(-0.22, -0.95), Vector2(0.22, -0.95), Vector2(0.36, 0.45), Vector2(0.2, 0.95), Vector2(-0.2, 0.95), Vector2(-0.36, 0.45)]
	for s in [-0.5, 0.42]:
		o.lastra(Transform3D(Basis.from_euler(Vector3(-0.16, 0, r.randf_range(-0.05, 0.05))), Vector3(s, 0.98, -0.2)), c, 0.3, k(l, r.randf_range(0.85, 1.1)))
		o.lastra(Transform3D(Basis.from_euler(Vector3(-0.16, 0, 0)), Vector3(s, 0.98, -0.03)), c.map(func(v: Vector2) -> Vector2: return v * 0.84), 0.03, NERO if s < 0 else k(l, 1.2))
	b(o, Vector3(0.95, 0.65, 0.1), Vector3(0.05, 1.3, 0.05), LEGNO, Vector3(-14, 0, 8))
	b(o, Vector3(0.9, 0.12, 0.27), Vector3(0.24, 0.3, 0.04), k(FERRO, 1.6), Vector3(-14, 0, 8))


static func _candele_appese(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	for x in [-0.9, 0.9]:
		b(o, Vector3(x, 0.85, -0.2), Vector3(0.08, 1.7, 0.08), LEGNO)
	for z in [-0.28, -0.04]:
		b(o, Vector3(0, 1.66, z), Vector3(1.9, 0.05, 0.05), LEGNO)
		for i in 12:
			ci(o, Vector3(-0.8 + i * 0.145, 1.62, z), 0.028, 0.045, r.randf_range(0.42, 0.52), CERA, 6, Vector3(180, 0, 0))
	ci(o, Vector3(0, 0, 0.18), 0.28, 0.33, 0.45, FERRO, 9)
	ci(o, Vector3(0, 0.42, 0.18), 0.29, 0.29, 0.03, k(CERA, 0.9), 9)


static func _scrittoio(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.8, 0), Vector3(1.8, 0.08, 0.75), k(LEGNO, 1.2))
	for x in [-0.72, 0.72]:
		b(o, Vector3(x, 0.38, 0), Vector3(0.36, 0.76, 0.65), LEGNO)
	for i in 7:
		b(o, Vector3(r.randf_range(-0.7, 0.4), 0.85 + i * 0.006, r.randf_range(-0.1, 0.24)), Vector3(0.26, 0.008, 0.34), CERA, Vector3(0, r.randf_range(-40, 40), 0))
	for i in 4:
		b(o, Vector3(0.6, 0.88 + i * 0.08, -0.12), Vector3(0.36, 0.075, 0.27), [ROSSO, VERDE, SCURO, Color(0.14, 0.17, 0.26)][i], Vector3(0, r.randf_range(-18, 18), 0))
	ci(o, Vector3(0.2, 0.84, -0.24), 0.05, 0.04, 0.09, NERO, 7)
	lama(o, Vector3(0.2, 0.9, -0.24), Vector3(0.32, 1.22, -0.26), 0.02, TELA)
	cero(o, Vector3(-0.78, 0.84, -0.22), 0.26)


# ------------------------------------------------------------------ al posto dei modelli generici rimasti (paiolo, armadio, tappeto, tombe)
static func _paiolo(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		lama(o, Vector3(cos(a) * 0.42, 0, sin(a) * 0.42), Vector3(0, 1.35, 0), 0.028, FERRO)
	for i in 5:
		o.rock(Vector3(cos(i * 1.26) * 0.3, 0.05, sin(i * 1.26) * 0.3), Vector3(0.2, 0.14, 0.17), k(PIETRA, r.randf_range(0.6, 1.0)), 0.08, 0.3, i * 1.1)
	pl(o, Vector3(0, 0.05, 0), Vector3(0.2, 0.05, 0.2), Color(0.55, 0.13, 0.03, 0.8), 7, 3)
	ci(o, Vector3(0, 0.34, 0), 0.2, 0.34, 0.16, k(FERRO, 1.1), 10)
	ci(o, Vector3(0, 0.5, 0), 0.34, 0.3, 0.26, k(FERRO, 1.3), 10)
	ci(o, Vector3(0, 0.75, 0), 0.34, 0.34, 0.04, k(FERRO, 1.7), 10)
	ci(o, Vector3(0, 0.77, 0), 0.27, 0.27, 0.03, [Color(0.24, 0.13, 0.06), Color(0.2, 0.19, 0.08)][r.randi() % 2], 10)      # la zuppa
	for i in 4:
		pl(o, Vector3(r.randf_range(-0.16, 0.16), 0.8, r.randf_range(-0.16, 0.16)), Vector3(0.05, 0.025, 0.04), Color(0.4, 0.26, 0.1), 5, 3)
	lama(o, Vector3(0.05, 0.72, 0.02), Vector3(0.36, 1.12, 0.2), 0.022, k(LEGNO, 1.4))


static func _guardaroba(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var l := k(LEGNO, r.randf_range(0.8, 1.15))
	b(o, Vector3(0, 0.98, -0.06), Vector3(1.7, 1.9, 0.66), l)
	b(o, Vector3(0, 0.06, -0.04), Vector3(1.8, 0.12, 0.74), k(l, 0.7))
	b(o, Vector3(0, 1.98, -0.04), Vector3(1.86, 0.12, 0.78), k(l, 1.35))
	for s in [-0.42, 0.42]:
		b(o, Vector3(s, 1.02, 0.29), Vector3(0.78, 1.66, 0.05), k(l, 1.2))
		b(o, Vector3(s, 1.4, 0.32), Vector3(0.5, 0.64, 0.03), k(l, 0.8))
		b(o, Vector3(s, 0.6, 0.32), Vector3(0.5, 0.5, 0.03), k(l, 0.8))
		pl(o, Vector3(s * 0.16, 1.0, 0.34), Vector3(0.035, 0.035, 0.03), FERRO, 6, 3)
	b(o, Vector3(-0.4, 2.12, -0.08), Vector3(0.62, 0.18, 0.44), k(SCURO, 1.4), Vector3(0, r.randf_range(-8, 8), 0))      # una valigia di paglia, sopra
	ci(o, Vector3(0.48, 2.04, -0.05), 0.17, 0.14, 0.2, k(TELA, 0.8), 9)


static func _tappeto_casa(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var tinte := [Color(0.27, 0.1, 0.08), Color(0.12, 0.16, 0.2), Color(0.25, 0.19, 0.09), Color(0.16, 0.18, 0.11)]
	var n := r.randi() % 4
	b(o, Vector3(0, 0.045, 0), Vector3(2.7, 0.03, 1.7), k(tinte[n], 0.65))
	for i in 9:      # strisce tessute, consumate nel mezzo
		var c: Color = tinte[n] if i % 2 == 0 else (k(TELA, 0.62) if i % 4 == 1 else tinte[(n + 1) % 4])
		b(o, Vector3(-1.16 + i * 0.29, 0.062, 0), Vector3(0.27, 0.016, 1.5), k(c, r.randf_range(0.85, 1.15)))
	for s in [-1.0, 1.0]:
		for i in 12:
			b(o, Vector3(s * 1.4, 0.05, -0.77 + i * 0.14), Vector3(0.13, 0.015, 0.035), k(TELA, 0.6), Vector3(0, r.randf_range(-18, 18), 0))


static func _arca_ossa(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.24, 0), Vector3(1.0, 0.48, 0.62), k(PIETRA, 0.95))
	b(o, Vector3(r.randf_range(-0.06, 0.06), 0.53, r.randf_range(-0.04, 0.04)), Vector3(1.08, 0.11, 0.7), k(PIETRA, 1.25), Vector3(0, r.randf_range(-7, 7), 0))
	b(o, Vector3(0, 0.3, 0.32), Vector3(0.05, 0.26, 0.02), NERO)
	b(o, Vector3(0, 0.34, 0.32), Vector3(0.2, 0.05, 0.02), NERO)
	teschio(o, Vector3(r.randf_range(-0.25, 0.25), 0.72, 0), 0.26)
	cero(o, Vector3(0.38, 0.58, 0.12), 0.16, false)


static func _cippo(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.1, 0), Vector3(0.95, 0.2, 0.8), k(PIETRA, 0.75))
	b(o, Vector3(0, 0.65, -0.05), Vector3(0.62, 1.0, 0.3), PIETRA, Vector3(r.randf_range(-5, 3), 0, r.randf_range(-4, 4)))
	b(o, Vector3(0, 1.34, -0.05), Vector3(0.13, 0.5, 0.13), k(PIETRA, 1.2))
	b(o, Vector3(0, 1.4, -0.05), Vector3(0.4, 0.12, 0.13), k(PIETRA, 1.2))
	for i in 3:
		b(o, Vector3(0, 0.86 - i * 0.14, 0.115), Vector3(0.36 - i * 0.05, 0.035, 0.02), NERO)
	for i in 3:
		pl(o, Vector3(-0.2 + i * 0.2, 0.25, 0.3), Vector3(0.08, 0.05, 0.06), Color(0.3, 0.12, 0.1), 6, 3)      # fiori secchi


# ------------------------------------------------------------------ Castel Malora
const VELLUTO := Color(0.3, 0.04, 0.06)
const MOGANO := Color(0.2, 0.09, 0.055)


## sale verso il muro: gradini di marmo, guida di velluto, balaustre
static func _scalone(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	for i in 8:
		var z := 1.35 - i * 0.36
		var h := 0.2 + i * 0.24
		b(o, Vector3(0, h * 0.5, z - 0.02), Vector3(4.2, h, 0.38), k(MARMO, 0.75 + 0.035 * i), Vector3.ZERO, 0.03)
		b(o, Vector3(0, h + 0.012, z), Vector3(1.9, 0.03, 0.39), k(VELLUTO, 0.9 + 0.06 * i))
		for s in [-1.0, 1.0]:
			b(o, Vector3(s * 0.99, h + 0.014, z), Vector3(0.09, 0.03, 0.39), ORO)
			ci(o, Vector3(s * 2.22, h * 0.6, z), 0.07, 0.05, 0.72 + h * 0.4, k(MARMO, 1.1), 6)
	for s in [-1.0, 1.0]:
		b(o, Vector3(s * 2.24, 0.62, 1.5), Vector3(0.42, 1.24, 0.42), k(MARMO, 0.95))
		pl(o, Vector3(s * 2.24, 1.42, 1.5), Vector3(0.2, 0.22, 0.2), k(MARMO, 1.2), 9, 6)
		lama(o, Vector3(s * 2.22, 1.02, 1.4), Vector3(s * 2.22, 2.78, -1.2), 0.11, MOGANO)


## la torta di Ottavia in mezzo, i piatti mai toccati, nove candele
static func _tavola_festa(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.76, 0), Vector3(6.7, 0.1, 1.5), MOGANO)
	b(o, Vector3(0, 0.825, 0), Vector3(6.75, 0.03, 1.55), k(TELA, 1.15))
	for s in [-1.0, 1.0]:
		b(o, Vector3(0, 0.62, s * 0.78), Vector3(6.75, 0.42, 0.03), k(TELA, 0.95))
		for x in [-2.7, 0.0, 2.7]:
			ci(o, Vector3(x, 0, s * 0.5), 0.09, 0.07, 0.74, MOGANO, 6)
		for i in 6:
			var x := -2.8 + i * 1.12
			ci(o, Vector3(x, 0.84, s * 0.5), 0.17, 0.2, 0.03, k(OSSO, 1.2), 10)
			pl(o, Vector3(x, 0.89, s * 0.5), Vector3(0.1, 0.05, 0.09), k(RUGGINE, r.randf_range(0.5, 1.0)), 6, 4)
			b(o, Vector3(x + 0.26, 0.85, s * 0.5), Vector3(0.025, 0.015, 0.26), k(MARMO, 1.2))
			ci(o, Vector3(x + 0.2, 0.84, s * 0.24), 0.05, 0.07, 0.2, Color(0.4, 0.05, 0.07), 7)
	ci(o, Vector3(0, 0.84, 0), 0.42, 0.4, 0.26, k(OSSO, 1.3), 12)
	ci(o, Vector3(0, 1.1, 0), 0.3, 0.28, 0.22, k(OSSO, 1.45), 12)
	for i in 9:
		var a := TAU * i / 9.0
		cero(o, Vector3(cos(a) * 0.2, 1.3, sin(a) * 0.2), 0.13)
	for x in [-1.7, 1.7]:
		ci(o, Vector3(x, 0.84, 0), 0.14, 0.04, 0.35, ORO, 8)
		b(o, Vector3(x, 1.22, 0), Vector3(0.6, 0.05, 0.06), ORO)
		for q in 3:
			cero(o, Vector3(x + (q - 1) * 0.27, 1.24, 0), 0.2)
	luce(Vector3(-1.7, 2.0, 0.3))
	luce(Vector3(1.7, 2.0, 0.3))


## appeso al muro (fronte +Z), un poco inclinato verso chi guarda: ognuno ha il suo segno
static func _ritratto(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var v := int((r.seed - hash("ritratto") % 100000) / 101) % 5
	var g := Vector3(-14, 0, 0)
	b(o, Vector3(0, 1.75, 0.12), Vector3(1.26, 1.66, 0.1), ORO, g)
	b(o, Vector3(0, 1.75, 0.18), Vector3(1.02, 1.42, 0.05), [Color(0.07, 0.11, 0.13), Color(0.12, 0.08, 0.05), Color(0.1, 0.1, 0.08), Color(0.11, 0.05, 0.06), Color(0.06, 0.08, 0.06)][v], g)
	var abito: Color = [Color(0.09, 0.17, 0.24), Color(0.27, 0.16, 0.07), Color(0.58, 0.55, 0.47), Color(0.22, 0.03, 0.05), Color(0.09, 0.15, 0.09)][v]
	pl(o, Vector3(0, 1.42, 0.3), Vector3(0.36, 0.34, 0.06), abito, 8, 5)
	pl(o, Vector3(0, 1.93, 0.18), Vector3(0.17, 0.22, 0.07), k(OSSO, 1.05), 8, 6)
	for x in [-0.065, 0.065]:
		b(o, Vector3(x, 1.95, 0.255), Vector3(0.045, 0.045, 0.02), NERO)
	match v:
		0:      # l'annegato: l'acqua gli arriva al collo
			b(o, Vector3(0, 1.5, 0.37), Vector3(1.0, 0.5, 0.03), Color(0.08, 0.22, 0.27), g)
			for i in 3:
				b(o, Vector3(0, 1.36 + i * 0.15, 0.4 - i * 0.03), Vector3(0.9 - i * 0.12, 0.025, 0.02), Color(0.3, 0.45, 0.48), g)
		1:      # quello col cane
			pl(o, Vector3(0.28, 1.32, 0.38), Vector3(0.15, 0.13, 0.06), k(SCURO, 0.7), 7, 5)
			pl(o, Vector3(0.3, 1.5, 0.35), Vector3(0.09, 0.1, 0.06), k(SCURO, 0.9), 7, 5)
			b(o, Vector3(0.24, 1.6, 0.33), Vector3(0.04, 0.1, 0.03), SCURO)
			b(o, Vector3(0.36, 1.6, 0.33), Vector3(0.04, 0.1, 0.03), SCURO)
		2:      # la sposa
			pl(o, Vector3(0, 2.0, 0.13), Vector3(0.28, 0.3, 0.05), k(TELA, 1.6), 9, 6)
			b(o, Vector3(-0.27, 1.75, 0.2), Vector3(0.1, 0.6, 0.03), k(TELA, 1.5), Vector3(-14, 0, -10))
			b(o, Vector3(0.27, 1.75, 0.2), Vector3(0.1, 0.6, 0.03), k(TELA, 1.5), Vector3(-14, 0, 10))
		3:      # il bruciato: meta' tela e' nera
			b(o, Vector3(0.26, 1.72, 0.3), Vector3(0.5, 1.3, 0.05), NERO, Vector3(-14, 0, 6))
			for i in 4:
				b(o, Vector3(0.0, 1.3 + i * 0.27, 0.36 - i * 0.05), Vector3(0.03, 0.12, 0.02), Color(0.9, 0.3, 0.06, 0.4), Vector3(0, 0, 20))
		4:      # Ansaldo: una clessidra in mano
			ci(o, Vector3(-0.24, 1.3, 0.4), 0.09, 0.02, 0.12, ORO, 6)
			ci(o, Vector3(-0.24, 1.42, 0.38), 0.02, 0.09, 0.12, ORO, 6)
	b(o, Vector3(0, 0.86, 0.22), Vector3(0.44, 0.1, 0.04), k(ORO, 0.8))


static func _libreria(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 1.25, -0.32), Vector3(1.94, 2.5, 0.1), k(MOGANO, 0.6))
	for s in [-1.0, 1.0]:
		b(o, Vector3(s * 0.94, 1.25, -0.06), Vector3(0.09, 2.5, 0.6), MOGANO)
	b(o, Vector3(0, 2.52, -0.04), Vector3(2.02, 0.12, 0.7), k(MOGANO, 1.4))
	var tinte := [Color(0.27, 0.08, 0.06), Color(0.1, 0.15, 0.2), Color(0.12, 0.17, 0.1), Color(0.3, 0.22, 0.1), Color(0.2, 0.16, 0.14)]
	for y in 5:
		b(o, Vector3(0, 0.08 + y * 0.48, -0.04), Vector3(1.84, 0.06, 0.58), k(MOGANO, 1.15))
		var x := -0.86
		while x < 0.8:
			var w := r.randf_range(0.06, 0.13)
			var h := r.randf_range(0.28, 0.39)
			if r.randf() > 0.13:
				b(o, Vector3(x + w * 0.5, 0.11 + y * 0.48 + h * 0.5, 0.02 + r.randf_range(-0.04, 0.05)), Vector3(w * 0.92, h, 0.34), k(tinte[r.randi() % 5], r.randf_range(0.7, 1.35)), Vector3(0, 0, r.randf_range(-3, 3)))
			x += w
	b(o, Vector3(r.randf_range(-0.5, 0.5), 2.62, 0.0), Vector3(0.4, 0.1, 0.3), tinte[3], Vector3(0, 25, 0))


static func _letto_baldacchino(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.32, 0), Vector3(1.9, 0.4, 1.95), MOGANO)
	b(o, Vector3(0, 0.58, 0.05), Vector3(1.74, 0.2, 1.76), k(TELA, 1.1))
	b(o, Vector3(0, 0.7, 0.35), Vector3(1.84, 0.08, 1.26), VELLUTO)
	for s in [-1.0, 1.0]:
		pl(o, Vector3(s * 0.42, 0.76, -0.62), Vector3(0.34, 0.11, 0.22), k(TELA, 1.35), 8, 5)
		for z in [-0.9, 0.9]:
			ci(o, Vector3(s * 0.88, 0, z), 0.08, 0.06, 2.4, MOGANO, 7)
			pl(o, Vector3(s * 0.88, 2.46, z), Vector3(0.1, 0.12, 0.1), ORO, 7, 5)
		b(o, Vector3(s * 0.9, 1.5, -0.62), Vector3(0.07, 1.8, 0.5), k(VELLUTO, 0.75))
		b(o, Vector3(s * 0.9, 2.3, 0), Vector3(0.08, 0.22, 1.8), VELLUTO)
	b(o, Vector3(0, 1.4, -0.94), Vector3(1.8, 1.5, 0.08), k(MOGANO, 1.2))
	for z in [-0.9, 0.9]:
		b(o, Vector3(0, 2.3, z), Vector3(1.8, 0.22, 0.08), VELLUTO)


static func _cavallo_dondolo(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	var c := k(OSSO, 1.05)
	for s in [-1.0, 1.0]:
		o.tubo([Vector3(-0.55, 0.2, s * 0.2), Vector3(-0.25, 0.06, s * 0.2), Vector3(0.25, 0.06, s * 0.2), Vector3(0.55, 0.2, s * 0.2)], [0.04, 0.05, 0.05, 0.04], 5, k(VELLUTO, 1.4))
		for x in [-0.27, 0.27]:
			lama(o, Vector3(x * 1.25, 0.09, s * 0.2), Vector3(x, 0.55, s * 0.11), 0.05, c)
	pl(o, Vector3(0, 0.64, 0), Vector3(0.4, 0.18, 0.17), c, 9, 6)
	o.tubo([Vector3(0.28, 0.68, 0), Vector3(0.42, 0.92, 0), Vector3(0.46, 1.06, 0)], [0.14, 0.1, 0.09], 7, c)
	pl(o, Vector3(0.58, 1.05, 0), Vector3(0.2, 0.1, 0.09), c, 8, 5)
	b(o, Vector3(0.4, 1.02, 0), Vector3(0.09, 0.34, 0.05), k(SCURO, 0.7), Vector3(0, 0, 18))
	b(o, Vector3(0, 0.82, 0), Vector3(0.32, 0.05, 0.36), VELLUTO)
	pl(o, Vector3(0.62, 1.1, 0.09), Vector3(0.025, 0.025, 0.02), NERO, 5, 3)


static func _armatura(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	var c := k(FERRO, 2.1)
	b(o, Vector3(0, 0.1, 0), Vector3(0.86, 0.2, 0.86), MOGANO)
	for s in [-1.0, 1.0]:
		ci(o, Vector3(s * 0.14, 0.2, 0), 0.1, 0.12, 0.72, c, 7)
		pl(o, Vector3(s * 0.35, 1.45, 0), Vector3(0.16, 0.13, 0.16), k(c, 1.2), 8, 5)
		o.tubo([Vector3(s * 0.38, 1.4, 0), Vector3(s * 0.42, 1.1, 0.04), Vector3(s * 0.3, 0.88, 0.2)], [0.08, 0.07, 0.07], 6, c)
	ci(o, Vector3(0, 0.88, 0), 0.22, 0.31, 0.62, c, 9)
	ci(o, Vector3(0, 1.5, 0), 0.1, 0.1, 0.1, NERO, 7)
	pl(o, Vector3(0, 1.74, 0), Vector3(0.18, 0.22, 0.19), k(c, 1.1), 9, 6)
	b(o, Vector3(0, 1.75, 0.17), Vector3(0.24, 0.035, 0.07), NERO)
	pl(o, Vector3(0, 2.0, -0.04), Vector3(0.06, 0.14, 0.17), VELLUTO, 6, 4)
	lama(o, Vector3(0.3, 0.2, 0.26), Vector3(0.3, 2.25, 0.26), 0.04, SCURO)
	b(o, Vector3(0.3, 2.3, 0.26), Vector3(0.12 + r.randf() * 0.2, 0.36, 0.04), k(c, 1.3))


## il meccanismo della torre: un quadrante alto senza lancette (le mette castello.gd), ruote, il pendolo fermo di traverso
static func _orologio_malora(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.2, 0), Vector3(4.9, 0.4, 1.8), k(PIETRA, 0.8))
	b(o, Vector3(0, 0.45, -0.1), Vector3(4.5, 0.12, 1.5), MOGANO)
	for s in [-1.0, 1.0]:
		b(o, Vector3(s * 2.0, 1.75, -0.4), Vector3(0.36, 2.6, 0.5), k(FERRO, 1.4))
		b(o, Vector3(s * 2.0, 3.1, -0.4), Vector3(0.5, 0.2, 0.62), ORO)
	b(o, Vector3(0, 3.1, -0.4), Vector3(4.0, 0.22, 0.4), k(FERRO, 1.5))
	var g := Vector3(62, 0, 0)      # il quadrante e' inclinato all'indietro: dall'alto si legge
	ci(o, Vector3(0, 1.75, 0.05), 1.36, 1.36, 0.16, ORO, 28, g)
	ci(o, Vector3(0, 1.8, 0.13), 1.22, 1.22, 0.14, k(OSSO, 1.25), 28, g)
	var t := Basis.from_euler(g * PI / 180.0)
	for i in 12:
		var a := TAU * i / 12.0
		var q := Vector3(0, 1.8, 0.13) + t * Vector3(sin(a) * 1.0, 0.16, -cos(a) * 1.0)
		o.box(Transform3D(t * Basis(Vector3.UP, -a), q), Vector3(0.07 if i % 3 != 0 else 0.13, 0.03, 0.26), NERO, 0.0)
	for e in [[-1.45, 1.0, 0.45, 0.42], [1.45, 0.95, 0.5, 0.36], [1.0, 0.75, 0.65, 0.24], [-1.0, 0.7, 0.7, 0.22]]:
		var p := Vector3(e[0], e[1], e[2])
		ci(o, p, e[3], e[3], 0.12, ORO, 16, Vector3(70, 0, 0))
		var tt := Basis(Vector3.RIGHT, deg_to_rad(70))
		for i in 10:
			var a := TAU * i / 10.0
			o.box(Transform3D(tt * Basis(Vector3.UP, a), p + tt * Vector3(sin(a) * (e[3] + 0.04), 0.06, cos(a) * (e[3] + 0.04))), Vector3(0.09, 0.1, 0.12), k(ORO, 0.85), 0.03)
	lama(o, Vector3(0, 0.95, 0.7), Vector3(0.75, 0.42, 0.95), 0.045, ORO)
	pl(o, Vector3(0.8, 0.5, 0.95), Vector3(0.2, 0.2, 0.08), k(ORO, 1.25), 10, 6)
	luce(Vector3(0, 2.6, 1.3))


static func _bara_bimba(o: W3DBuilder, r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.2, 0), Vector3(1.86, 0.4, 0.92), k(MARMO, 0.7))
	b(o, Vector3(0, 0.58, 0), Vector3(1.46, 0.38, 0.58), k(OSSO, 1.5))
	b(o, Vector3(0, 0.8, 0), Vector3(1.54, 0.08, 0.66), k(OSSO, 1.65))
	b(o, Vector3(-0.12, 0.85, 0), Vector3(0.66, 0.02, 0.06), ORO)
	b(o, Vector3(-0.28, 0.85, 0), Vector3(0.06, 0.02, 0.3), ORO)
	for i in 9:
		pl(o, Vector3(r.randf_range(-0.7, 0.7), 0.44, r.randf_range(0.34, 0.42)), Vector3(0.07, 0.06, 0.07), [k(TELA, 1.5), Color(0.38, 0.14, 0.2)][i % 2], 6, 4)
	cero(o, Vector3(-0.84, 0.4, 0.36), 0.3)
	cero(o, Vector3(0.84, 0.4, 0.36), 0.22)
	luce(Vector3(0, 1.5, 0.4))


static func _spinetta(o: W3DBuilder, _r: RandomNumberGenerator) -> void:
	b(o, Vector3(0, 0.82, -0.1), Vector3(1.9, 0.28, 0.74), MOGANO)
	b(o, Vector3(0, 0.78, 0.32), Vector3(1.56, 0.12, 0.26), k(MOGANO, 1.3))
	for i in 14:
		b(o, Vector3(-0.7 + i * 0.108, 0.86, 0.33), Vector3(0.095, 0.04, 0.22), k(OSSO, 1.4))
		if i % 7 not in [2, 6]:
			b(o, Vector3(-0.646 + i * 0.108, 0.895, 0.28), Vector3(0.05, 0.04, 0.13), NERO)
	b(o, Vector3(0, 1.3, -0.36), Vector3(1.84, 0.8, 0.07), k(MOGANO, 1.2), Vector3(-12, 0, 0))
	b(o, Vector3(0, 1.2, -0.05), Vector3(0.5, 0.36, 0.03), k(OSSO, 1.4), Vector3(-22, 0, 0))
	for s in [-1.0, 1.0]:
		ci(o, Vector3(s * 0.82, 0, 0.1), 0.06, 0.08, 0.7, MOGANO, 6)
		cero(o, Vector3(s * 0.78, 0.97, -0.05), 0.22)
	ci(o, Vector3(0, 0, 0.78), 0.18, 0.22, 0.5, MOGANO, 8)
	luce(Vector3(0, 1.8, 0.4))
