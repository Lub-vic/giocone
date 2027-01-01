class_name OggettiScene
extends RefCounted
## GLI OGGETTI DEL MONDO SONO SCENE DI GODOT (5 dic): ogni tipo ha una cartella scenes/oggetti/<tipo>/ con una scena per
## variante (<tipo>_1.tscn, <tipo>_2.tscn...). Ogni pezzo (tronco, ramo, chioma...) e' un nodo MeshInstance3D: in Godot
## si sposta, si gira, si scala, si duplica, si cancella; il colore del suo materiale TINGE il pezzo; si possono aggiungere
## pezzi nuovi con le forme di Godot (BoxMesh, SphereMesh...: prendono il colore del materiale). Una variante nuova =
## una scena nuova nella cartella (anche copiandone una). Il mondo sceglie a caso una variante per ogni oggetto e la gira.
## Le collisioni stanno nella meta "cols" della radice (cerchi ["c", centro, raggio] e scatole ["b", centro, mezze misure,
## rotazione], relativi all'oggetto) e le luci finte nella meta "lamps" (Vector4: posizione, forza).
## Mentre si gioca i pezzi di un blocco di terreno si uniscono in una mesh sola (solo per andare veloci).
## I tipi senza cartella si costruiscono ancora dal codice, che serve anche a fare varianti nuove (nuova_variante).
## Gli edifici (case, mulini, granai, torri, grandi strutture) restano nel codice: hanno porte e interni.

const DIR := "res://scenes/oggetti/"
## tipo -> [descrizione, quante varianti fa oggetti_costruisci.gd]
const TIPI := {
	"quercia": ["Quercia", 5], "pino": ["Pino", 5], "abete_innevato": ["Abete innevato", 5], "cipresso": ["Cipresso", 5],
	"salice": ["Salice", 5], "albero_bruciato": ["Albero bruciato", 5], "albero_secco": ["Albero secco", 5],
	"cespuglio": ["Cespuglio", 6], "masso": ["Masso con sassi (scala e colore del bioma)", 6],
	"tronco_caduto": ["Tronco caduto", 4], "barile": ["Barile", 4], "cassa": ["Cassa", 4], "fieno": ["Mucchio di fieno", 3],
	"legnaia": ["Legnaia", 3], "carro": ["Carro", 3], "panca": ["Panca", 3], "cartello": ["Cartello", 3],
	"spaventapasseri": ["Spaventapasseri", 3], "pozzo": ["Pozzo", 2], "forca": ["Forca", 2], "pira": ["Pira accesa", 3],
	"lampione": ["Lampione", 4], "palo_recinto": ["Palo del recinto", 5], "assi_recinto": ["Assi del recinto (lunghe 1,6)", 5],
	"lapide": ["Lapide", 5], "croce": ["Croce", 5], "obelisco": ["Obelisco", 3], "sarcofago": ["Sarcofago", 3],
	"tomba_aperta": ["Tomba aperta", 3], "tumulo": ["Tumulo con croce", 4], "lapide_spezzata": ["Lapide spezzata", 3],
	"covoni": ["Covoni di fieno", 3], "edicola": ["Edicola votiva", 3], "arco_in_rovina": ["Arco in rovina", 3],
	"campanile_crollato": ["Campanile crollato", 2], "cerchio_di_menhir": ["Cerchio di menhir", 3],
	"albero_gigante": ["Grande albero morto", 3], "cerchio_di_funghi": ["Cerchio di funghi", 3],
	"funghi_giganti": ["Funghi giganti", 3], "stagno": ["Stagno di palude", 3], "guglie_di_ghiaccio": ["Guglie di ghiaccio", 3],
	"bocca_di_lava": ["Bocca di lava", 3], "colonne_crollate": ["Colonne crollate", 3], "ometto_di_pietre": ["Ometto di pietre", 3],
	"arco_di_roccia": ["Arco di roccia", 3], "carcassa_gigante": ["Carcassa gigante", 3], "mangrovia": ["Mangrovia", 4],
	"canneto": ["Canneto", 4], "pozza_di_fango": ["Pozza di fango", 3], "rovine_di_marmo": ["Rovine di marmo", 4],
	"guglia_di_basalto": ["Guglia di basalto", 4], "cumulo_di_cenere": ["Cumulo di cenere", 3],
	"blocchi_di_ghiaccio": ["Blocchi di ghiaccio", 4],
	# edifici (5 dic): la casa e' il corpo (muri, tetto, camino, porta, finestre); la meta "casa" ne da' le misure, che
	# decidono porta e tetto per le insegne. Il contorno (vialetto, recinto, cortile) lo fa il codice
	"casa": ["Casa (le misure stanno nella meta 'casa': porta a x = w/2, z = dz)", 12],
	"mulino": ["Mulino a vento", 3], "granaio": ["Granaio", 3], "stalla": ["Stalla", 3],
	"capanna_del_cacciatore": ["Capanna del cacciatore", 3], "torre_di_vedetta": ["Torre di vedetta in legno", 3],
	"palafitta": ["Palafitta della palude", 3], "rifugio_di_ghiaccio": ["Rifugio di ghiaccio", 3],
	"fornace": ["Fornace con ciminiera", 3],
	# kit della prigione umida (PrigionePezzi)
	"cella_sbarre": ["Cella con sbarre", 2], "muro_cella": ["Muro di cella", 2], "porta_cella": ["Porta di cella", 2], "ceppi_muro": ["Ceppi e catene al muro", 2],
	"branda": ["Branda con paglia", 3], "secchio": ["Secchio", 2], "scheletro_incatenato": ["Scheletro incatenato", 2],
	"grata_scolo": ["Grata di scolo", 2], "pozza_acqua": ["Pozza d'acqua", 3], "paglia_marcia": ["Paglia marcia", 3],
	"cappella": ["Cappella con campanile", 3], "campo_di_grano": ["Campo di grano", 2], "mausoleo": ["Mausoleo", 3],
	"lastra": ["Lastra del vialetto", 3],
	# grandi strutture: stanno dove le mette il piano del mondo; il segnaposto "Tesoro" (Marker3D) e' dove va il forziere
	"castello_in_rovina": ["Castello in rovina", 1], "monastero_in_rovina": ["Monastero in rovina", 3],
	"forte_di_palizzata": ["Forte di palizzata", 3], "anfiteatro_in_rovina": ["Anfiteatro in rovina", 3],
	"villaggio_abbandonato": ["Villaggio abbandonato", 3], "ingresso_di_miniera": ["Ingresso di miniera", 3],
	"tempio_nel_ghiaccio": ["Tempio nel ghiaccio", 3], "accampamento_di_banditi": ["Accampamento di banditi", 3],
}
## i tipi che c'erano quando sono state cotte le prime scene dei blocchi (quelle senza la meta "tipi")
const TIPI_PRIMI_BLOCCHI := ["quercia", "pino", "abete_innevato", "cipresso", "salice", "albero_bruciato", "albero_secco",
	"cespuglio", "masso", "tronco_caduto", "barile", "cassa", "fieno", "legnaia", "carro", "panca", "cartello",
	"spaventapasseri", "pozzo", "forca", "pira", "lampione", "palo_recinto", "assi_recinto", "lapide", "croce", "obelisco",
	"sarcofago", "tomba_aperta", "tumulo", "lapide_spezzata", "covoni", "edicola", "arco_in_rovina", "campanile_crollato",
	"cerchio_di_menhir", "albero_gigante", "cerchio_di_funghi", "funghi_giganti", "stagno", "guglie_di_ghiaccio",
	"bocca_di_lava", "colonne_crollate", "ometto_di_pietre", "arco_di_roccia", "carcassa_gigante", "mangrovia", "canneto",
	"pozza_di_fango", "rovine_di_marmo", "guglia_di_basalto", "cumulo_di_cenere", "blocchi_di_ghiaccio"]
## strutture dei biomi (W3DStructs.KINDS) -> tipo
const STRUTTURE := {
	"hay_stacks": "covoni", "shrine": "edicola", "ruined_arch": "arco_in_rovina", "bell_frame": "campanile_crollato",
	"stone_circle": "cerchio_di_menhir", "giant_tree": "albero_gigante", "mushroom_ring": "cerchio_di_funghi",
	"giant_mushrooms": "funghi_giganti", "bog_pond": "stagno", "ice_spire": "guglie_di_ghiaccio", "lava_vent": "bocca_di_lava",
	"fallen_columns": "colonne_crollate", "cairn": "ometto_di_pietre", "rock_arch": "arco_di_roccia",
	"bone_ribs": "carcassa_gigante", "mangrove": "mangrovia", "reed_clump": "canneto", "mud_pool": "pozza_di_fango",
	"marble_rubble": "rovine_di_marmo", "basalt_spire": "guglia_di_basalto", "ash_mound": "cumulo_di_cenere",
	"ice_boulder": "blocchi_di_ghiaccio",
	"mill": "mulino", "barn": "granaio", "stable": "stalla", "hunter_lodge": "capanna_del_cacciatore",
	"watchtower": "torre_di_vedetta", "swamp_hut": "palafitta", "ice_cabin": "rifugio_di_ghiaccio", "smelter": "fornace",
}
## gli edifici si fanno come li faceva il mondo (colori piu' saturi e contrastati, trame dipinte dal materiale); gli
## oggetti disegnati (alberi, cespugli, arredi) restano come sono stati approvati
const EDIFICI := ["casa", "cappella", "mausoleo", "lastra", "mulino", "granaio", "stalla", "capanna_del_cacciatore",
	"torre_di_vedetta", "palafitta", "rifugio_di_ghiaccio", "fornace", "castello_in_rovina", "monastero_in_rovina",
	"forte_di_palizzata", "anfiteatro_in_rovina", "villaggio_abbandonato", "ingresso_di_miniera", "tempio_nel_ghiaccio",
	"accampamento_di_banditi", "cattedrale"]


## un costruttore come quello degli edifici e degli oggetti del mondo (W3D._enqueue)
static var forma_casa := ""      # se non vuota, nuova_variante("casa") costruisce questa forma di CaseCampioni


static func costruttore_mondo(o: W3DBuilder) -> void:
	o.sat = 1.55
	o.con = 1.45
	o.auto_mat = true


## grandi strutture (W3DBig.KINDS) -> tipo
const GRANDI := {
	"castle_ruin": "castello_in_rovina", "monastery_ruin": "monastero_in_rovina", "palisade_fort": "forte_di_palizzata",
	"arena_ruin": "anfiteatro_in_rovina", "ghost_village": "villaggio_abbandonato", "mine_entrance": "ingresso_di_miniera",
	"ice_temple": "tempio_nel_ghiaccio", "bandit_camp": "accampamento_di_banditi",
}
## le tombe del cimitero: soglia del tiro a caso -> tipo (come il vecchio _grave_item)
const TOMBE := [[0.28, "lapide"], [0.5, "croce"], [0.62, "obelisco"], [0.74, "sarcofago"], [0.84, "tomba_aperta"],
	[0.93, "tumulo"], [1.01, "lapide_spezzata"]]

## mentre si costruiscono varianti nuove dal codice: le scene non si usano
static var spento := false

static var _cache := {}          # tipo -> Array di varianti appiattite {v, c, mt, cols, lamps, path}
static var _per_path := {}       # percorso della variante -> la stessa variante appiattita
static var _nuovi := {}          # percorso della variante di sempre -> quella rifatta per la grafica nuova
static var _inglesi := {}        # le varianti con una scritta, per chi gioca in inglese
static var _pronto := false
static var _w3d: W3D = null


## carica tutte le varianti (sul thread principale, prima che i blocchi del mondo si costruiscano in sottofondo)
static func prepara(forza := false) -> void:
	if _pronto and not forza:
		return
	_cache.clear()
	_per_path.clear()
	# le scene si leggono tutte insieme, su piu' thread: una alla volta l'avvio si allunga di molti secondi
	if not forza:
		for path: String in [W3DLandmarks.TORRE_SCENA, "res://scenes/rituale/scenario.tscn"]:      # li chiede subito dopo W3DLandmarks.prepara
			if not ResourceLoader.has_cached(path):
				ResourceLoader.load_threaded_request(path, "PackedScene")
		for tipo: String in TIPI.keys():
			for path in varianti(tipo):
				for p: String in [path, path.replace("scenes/oggetti/", "scenes/oggetti_nuovi/")]:      # anche la forma nuova
					if not ResourceLoader.has_cached(p) and ResourceLoader.exists(p):
						ResourceLoader.load_threaded_request(p, "PackedScene")
	for tipo: String in TIPI.keys():
		_carica(tipo, forza)
	for tipo: String in AlberiNuovi.TIPI:
		for path: String in varianti(tipo):
			var nuovo := path.replace("scenes/oggetti/", "scenes/oggetti_nuovi/")
			if ResourceLoader.exists(nuovo):
				var root := _leggi(nuovo).instantiate()
				var d := appiattisci(root)
				root.free()
				d["path"] = path
				_nuovi[path] = d
	var da_vestire: Array = []
	for tipo: String in TettiFuori.TIPI + DettagliGotici.TIPI + VesteNuova.TIPI.filter(func(q): return not q in TettiFuori.TIPI and not q in DettagliGotici.TIPI):
		for path: String in varianti(tipo):      # edifici e oggetti di legno restano quelli della loro scena: cambiano copertura e veste
			var nuovo := path.replace("scenes/oggetti/", "scenes/oggetti_nuovi/")
			var di: Dictionary = _per_path.get(path, {})
			if di.is_empty():
				continue
			var tetto := {}
			if (tipo in TettiFuori.TIPI or tipo in DettagliGotici.TIPI) and ResourceLoader.exists(nuovo):
				var root := _leggi(nuovo).instantiate()
				tetto = appiattisci(root)
				root.free()
			da_vestire.append([tipo, di, tetto])
	# solo conti su liste di vertici: si fanno su piu' thread, o l'avvio si allunga
	var fatti: Array = []
	fatti.resize(da_vestire.size())
	var gruppo := WorkerThreadPool.add_group_task(func(i: int) -> void: fatti[i] = VesteNuova.rifai(da_vestire[i][0], da_vestire[i][1], da_vestire[i][2]), da_vestire.size(), -1, true)
	WorkerThreadPool.wait_for_group_task_completion(gruppo)
	for d: Dictionary in fatti:
		_nuovi[d["path"]] = d
	var rifatti: Array = varianti("cattedrale") + [W3DLandmarks.CAMPANILE_NUOVO]
	for tipo: String in RovineGotiche.ROVINE + ArrediFuori.FUORI:
		rifatti += varianti(tipo)
	for path: String in rifatti:      # la cattedrale rifatta, il piede del campanile (CattedraleNuova) e le grandi rovine (RovineGotiche)
		_vesti(path)
	_pronto = true
	var tot := 0
	for k in _cache:
		tot += (_cache[k] as Array).size()
	print("OGGETTI SCENE tipi=%d varianti=%d" % [_cache.size(), tot])


## rilegge dal disco le varianti di un tipo solo (il laboratorio, dopo una modifica in Godot)
static func ricarica(tipo: String) -> void:
	prepara()
	_carica(tipo, true)


## la scena, presa dal caricamento in sottofondo se era stata chiesta
static func _leggi(path: String) -> PackedScene:
	if ResourceLoader.load_threaded_get_status(path) in [ResourceLoader.THREAD_LOAD_IN_PROGRESS, ResourceLoader.THREAD_LOAD_LOADED]:
		return ResourceLoader.load_threaded_get(path) as PackedScene
	return ResourceLoader.load(path) as PackedScene


static func _carica(tipo: String, forza: bool) -> void:
	var lst: Array = []
	for path in varianti(tipo):
		var ps: PackedScene = null
		if not forza and ResourceLoader.load_threaded_get_status(path) in [ResourceLoader.THREAD_LOAD_IN_PROGRESS, ResourceLoader.THREAD_LOAD_LOADED]:
			ps = ResourceLoader.load_threaded_get(path) as PackedScene
		if ps == null:
			ps = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE if forza else ResourceLoader.CACHE_MODE_REUSE) as PackedScene
		if ps == null:
			continue
		var root := ps.instantiate()
		var d := appiattisci(root)
		root.free()
		d["path"] = path
		if (d["v"] as PackedVector3Array).size() > 0:
			lst.append(d)
			_per_path[path] = d
	if lst.is_empty():
		_cache.erase(tipo)
	else:
		_cache[tipo] = lst


static func varianti(tipo: String) -> Array:
	var out: Array = []
	var dir := DIR + tipo + "/"
	if not DirAccess.dir_exists_absolute(dir):
		return out
	for f in DirAccess.get_files_at(dir):
		var ff := f.trim_suffix(".remap")
		if ff.ends_with(".tscn") or ff.ends_with(".scn"):
			if not out.has(dir + ff):
				out.append(dir + ff)
	out.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	return out


## la forma della grafica nuova per una variante: collisioni e luci restano quelle di sempre
static func _vesti(path: String) -> void:
	var nuovo := path.replace("scenes/oggetti/", "scenes/oggetti_nuovi/")
	if not ResourceLoader.exists(nuovo):
		return
	var root := _leggi(nuovo).instantiate()
	var g := appiattisci(root)
	root.free()
	var d := dati_file(path).duplicate() if path != nuovo else g
	for k: String in ["v", "c", "mt", "corvi"]:
		d[k] = g[k]
	d["path"] = path
	_nuovi[path] = d
	var altra := nuovo.replace(".tscn", "_en.tscn")      # una scritta: la stessa cosa in inglese
	if ResourceLoader.exists(altra):
		var re := _leggi(altra).instantiate()
		var e := appiattisci(re)
		re.free()
		var di := d.duplicate()
		for k: String in ["v", "c", "mt"]:
			di[k] = e[k]
		_inglesi[path] = di


## gli arredi degli interni (InterniPezzi) si caricano solo quando servono: il mondo non ne ha bisogno e l'avvio non si allunga
static func assicura(tipo: String) -> void:
	if not _cache.has(tipo) and InterniPezzi.TIPI.has(tipo):
		prepara()
		_carica(tipo, false)
		if tipo in ArrediGotici.ARREDI or tipo in CastelloPezzi.NUOVI:
			for path: String in varianti(tipo):
				_vesti(path)


static func ha(tipo: String) -> bool:
	return _pronto and not spento and _cache.has(tipo)


static func quante(tipo: String) -> int:
	return (_cache.get(tipo, []) as Array).size()


## mette nel costruttore una variante a caso del tipo nel punto di `t` (che puo' girarla e scalarla); con `gira` la
## gira anche a caso. `tinta` moltiplica i colori (sassi del bioma, pietre piu' verdi). false = il tipo non ha scene
static func metti(o: W3DBuilder, tipo: String, t: Transform3D, _p: Vector2, r: RandomNumberGenerator, cols: Array, lamps: Array = [], gira := true, tinta := Color(1, 1, 1)) -> bool:
	if not ha(tipo):
		return false
	var lst: Array = _cache[tipo]
	var d: Dictionary = lst[r.randi() % lst.size()]
	var t2 := t * Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3.ZERO) if gira else t
	if o.cotto_on and o.cotto_tipi.has(tipo):     # blocco cotto in una scena: i suoi nodi sono gia' stati messi tutti
		return true
	if o.registra:
		o.registro.append({"tipo": tipo, "path": str(d.get("path", "")), "t": t2, "tinta": tinta, "key": chiave(tipo, t.origin),
			"b": o, "v0": o.v.size(), "v1": o.v.size() + (d["v"] as PackedVector3Array).size()})
	_aggiungi(o, d, t2, cols, lamps, tinta)
	return true


## come si riconosce un oggetto generato dentro la scena del suo blocco: tipo e punto in cui il codice lo mette
static func chiave(tipo: String, at: Vector3) -> String:
	return "%s@%d,%d" % [tipo, roundi(at.x * 100.0), roundi(at.z * 100.0)]


## un oggetto gia' appiattito (un nodo piazzato a mano) nel punto di t
static func metti_dati(o: W3DBuilder, d: Dictionary, t: Transform3D, cols: Array, lamps: Array) -> void:
	_aggiungi(o, d, t, cols, lamps)


## la variante di casa dello stile `style` con le misure piu' vicine (se di quello stile non ce n'e', tra tutte)
static func casa_vicina(style: int, w: float, d: float) -> Dictionary:
	var best := {}
	var bs := INF
	for q: Dictionary in _cache.get("casa", []):
		var mc: Dictionary = q.get("casa", {})
		if mc.is_empty():
			continue
		var sc := pow(float(mc["w"]) - w, 2.0) + pow(float(mc["d"]) - d, 2.0) + (0.0 if int(mc.get("style", -1)) == style else 100.0)
		if sc < bs:
			bs = sc
			best = q
	return best


## la variante del tipo che tocca al punto p (sempre la stessa per quel punto)
static func variante_punto(tipo: String, p: Vector2) -> Dictionary:
	var lst: Array = _cache.get(tipo, [])
	if lst.is_empty():
		return {}
	return lst[posmod(hash(Vector2i(roundi(p.x * 10.0), roundi(p.y * 10.0))), lst.size())]


## una scena fuori dai tipi (la cattedrale cotta su misura): caricata e appiattita una volta sola
static func dati_file(path: String) -> Dictionary:
	if _per_path.has(path):
		return _per_path[path]
	if not ResourceLoader.exists(path):
		return {}
	var ps := ResourceLoader.load(path) as PackedScene
	if ps == null:
		return {}
	var root := ps.instantiate()
	var d := appiattisci(root)
	root.free()
	d["path"] = path
	_per_path[path] = d
	return d


## la variante salvata in `path` (gia' caricata), o vuoto
static func dati_di(path: String) -> Dictionary:
	return _per_path.get(path, {})


## la variante che il seme sceglie (per piazzarla a mano: da li' in poi resta quella)
static func variante_da_seme(tipo: String, seme: int) -> String:
	var vs := varianti(tipo)
	if vs.is_empty():
		return ""
	return str(vs[posmod(seme, vs.size())])


## una variante precisa (laboratorio)
static func metti_variante(o: W3DBuilder, tipo: String, i: int, t: Transform3D) -> bool:
	if not ha(tipo):
		return false
	var lst: Array = _cache[tipo]
	_aggiungi(o, lst[posmod(i, lst.size())], t, [], [])
	return true


static func _aggiungi(o: W3DBuilder, d: Dictionary, t: Transform3D, cols: Array, lamps: Array, tinta := Color(1, 1, 1)) -> void:
	if tracciare:
		traccia.append([str(d.get("path", "")), t.origin])
	var gesto := Gesti.tipo_di(str(d.get("path", "")))
	if gesto != "":
		o.gesti.append([gesto, t])
	if RovineVere.nuova:
		d = _nuovi.get(str(d.get("path", "")), d)      # grafica nuova: gli alberi rifatti (AlberiNuovi)
	if Loc.language() == Loc.EN:
		d = _inglesi.get(str(d.get("path", "")), d)
	var vv: PackedVector3Array = d["v"]
	var cc: PackedColorArray = d["c"]
	var mm: PackedFloat32Array = d["mt"]
	var n0 := o.v.size()
	o.mats()
	o.tagged = true
	o.v.append_array(t * vv)
	if tinta == Color(1, 1, 1):
		o.c.append_array(cc)
	else:
		for col in cc:
			o.c.append(Color(col.r * tinta.r, col.g * tinta.g, col.b * tinta.b, col.a))
	o.mt.resize(n0 * 4)
	o.mt.append_array(_segni_girati(mm, t.basis))
	for e in d["cols"]:
		cols.append(_sposta(e, t))
	for e in d["lamps"]:
		lamps.append(_sposta(e, t))
	for f in d.get("fumi", []):
		o.smokes.append(t * (f as Vector3))
	for q: Array in d.get("corvi", []):
		var cv: Array = [t * (q[0] as Vector3), float(q[1]) + t.basis.get_euler().y]
		if q.size() > 2:      # non e' un corvo: e' una figura che si volta (raggio)
			cv.append(q[2])
			if float(q[2]) > 0.0:      # +64: vertici che lo shader puo' far girare (Vita)
				for i in range(n0 * 4 + 3, o.mt.size(), 4):
					o.mt[i] += 64.0
		o.corvi.append(cv)


## una collisione (["c", centro, raggio] o ["b", centro, mezze misure, rotazione]) o una luce (Vector4) portata nel mondo
static func _sposta(e: Variant, t: Transform3D) -> Variant:
	if e is Vector4:
		var l: Vector4 = e
		var w := t * Vector3(l.x, l.y, l.z)
		return Vector4(w.x, w.y, w.z, l.w)
	if not (e is Array) or (e as Array).size() < 3:
		return e
	var a: Array = (e as Array).duplicate()
	var sc := t.basis.get_scale()
	var c: Vector2 = a[1]
	var w2 := t * Vector3(c.x, 0.0, c.y)
	a[1] = Vector2(w2.x, w2.z)
	if str(a[0]) == "c":
		a[2] = float(a[2]) * maxf(sc.x, sc.z)
	elif str(a[0]) == "b" and a.size() >= 4:
		var h: Vector2 = a[2]
		a[2] = Vector2(h.x * sc.x, h.y * sc.z)
		a[3] = float(a[3]) + t.basis.orthonormalized().get_euler().y
	return a


## tutti i pezzi visibili della scena in tre liste di vertici (come W3DBuilder): posizione, colore (per la tinta del
## materiale), materiale/disegno
static func appiattisci(root: Node) -> Dictionary:
	var d := {"v": PackedVector3Array(), "c": PackedColorArray(), "mt": PackedFloat32Array(),
		"cols": root.get_meta("cols", []), "lamps": root.get_meta("lamps", []), "fumi": root.get_meta("fumi", []), "corvi": root.get_meta("corvi", []),
		"casa": root.get_meta("casa", {}), "segni": {}, "pezzi": []}
	_raccogli(root, Transform3D.IDENTITY, d, true)
	return d


## IL FOGLIAME (grafica nuova): i pezzi delle chiome prendono il materiale 11 (foglie), 12 (foglie gia' modellate, i cespugli)
## o 13 (aghi), e al posto della venatura la direzione tonda della chioma: le foglie le disegna w3d.gdshader. Con la grafica
## di sempre questi numeri valgono 0, come prima.
const FRONDE := ["Quercia", "Salice", "Mangrovia", "Pino", "AbeteInnevato", "Cipresso", "Cespuglio", "AlberoBruciato", "AlberoSecco", "AlberoGigante", "Masso", "BoccaDiLava", "FunghiGiganti", "CerchioDiFunghi", "BlocchiDiGhiaccio", "Canneto", "PozzaDiFango", "Stagno", "TroncoCaduto"]
static var traccia: Array = []      # solo per la prova --vicino: [percorso, posto] degli oggetti messi
static var tracciare := false


## tombe, menhir e rovine sciolte: i pezzi di pietra grigia prendono la pietra dei massi (15); legno, muschio e luci restano
const PIETRE := ["Lapide", "Croce", "Obelisco", "Sarcofago", "TombaAperta", "CerchioDiMenhir", "OmettoDiPietre", "ArcoDiRoccia", "ArcoInRovina",
	"ColonneCrollate", "RovineDiMarmo", "GugliaDiBasalto", "Edicola", "BlocchiDiGhiaccio"]


static func _pietra(d: Dictionary, v0: int) -> void:
	var cc: PackedColorArray = d["c"]
	var mm: PackedFloat32Array = d["mt"]
	for i in range(v0, cc.size()):
		var c := cc[i]
		var alto := maxf(c.r, maxf(c.g, c.b))
		if c.a > 0.99 and mm[i * 4 + 3] == W3DBuilder.DISEGNO and alto > 0.09 and alto - minf(c.r, minf(c.g, c.b)) < alto * 0.2:
			mm[i * 4 + 3] = W3DBuilder.DISEGNO + 15.0
	d["mt"] = mm


## stracci, panni e bandiere si muovono col vento (scripts/vento.gd): lo shader li riconosce da un materiale "liscio" appena spostato
const STOFFE := ["Stoff", "Pann", "Band", "Stend", "Cenc", "Strac", "Telo", "Teli", "Velo", "Lenz", "Tend", "Gonfal"]


static func _stoffa(nome: String, d: Dictionary, v0: int) -> void:
	if not STOFFE.any(func(x): return nome.begins_with(x)):
		return
	var mm: PackedFloat32Array = d["mt"]
	for i in range(v0 * 4 + 3, mm.size(), 4):
		if is_equal_approx(fmod(mm[i], 16.0), 7.0):
			mm[i] += 0.2
	d["mt"] = mm


## le fiammelle di lampioni, ceri e fuochi (i vertici accesi dei pezzi "Cera" e "Fiamma") si piegano col vento: nella venatura
## si scrive quanto ogni punto sta sopra il suo stoppino, che resta fermo (w3d.gdshader)
static func _fiammella(nome: String, d: Dictionary, v0: int) -> void:
	if not (nome.begins_with("Cera") or nome.begins_with("Fiamma")) or d.get("pianta", false):
		return
	var vv: PackedVector3Array = d["v"]
	var cc: PackedColorArray = d["c"]
	var mm: PackedFloat32Array = d["mt"]
	var gruppi: Array = []      # [centro, base, cima, vertici]
	for i in range(v0, vv.size()):
		if cc[i].a > 0.98 or cc[i].r < cc[i].b * 1.5:
			continue
		var mio: Array = []
		for g: Array in gruppi:
			if Vector2(vv[i].x - g[0].x, vv[i].z - g[0].z).length() < 0.16 and vv[i].y > g[1] - 0.4 and vv[i].y < g[2] + 0.4:
				mio = g
				break
		if mio.is_empty():
			mio = [vv[i], vv[i].y, vv[i].y, []]
			gruppi.append(mio)
		mio[1] = minf(mio[1], vv[i].y)
		mio[2] = maxf(mio[2], vv[i].y)
		(mio[3] as Array).append(i)
	for g: Array in gruppi:
		if g[2] - g[1] > 0.9 or g[2] - g[1] < 0.02:
			continue
		for i: int in g[3]:
			mm[i * 4] = 0.0
			mm[i * 4 + 1] = vv[i].y - g[1]
			mm[i * 4 + 2] = 0.0
			mm[i * 4 + 3] = W3DBuilder.DISEGNO + 7.4
	d["mt"] = mm


static func _fronda(nome: String, d: Dictionary, v0: int) -> void:
	if d.get("pietra", false):
		_pietra(d, v0)
	if not d.get("pianta", false):
		return
	var m := 0.0
	for q: Array in [["Chioma", 11.0], ["Fiamma", 11.0], ["Cuore", 11.0], ["RamiCadenti", 12.0], ["Foglie", 12.0], ["Palco", 13.0],
			["Tronco", 14.0], ["Costole", 14.0], ["Radici", 14.0], ["Ramo", 14.0], ["Fusti", 14.0], ["Masso", 15.0], ["Cono", 15.0], ["Crosta", 15.0], ["Sasso", 15.0], ["Cappello", 12.0], ["Specchio", 18.0]]:
		if nome.begins_with(q[0]):
			m = q[1]
	if m == 0.0 or (m == 14.0 and nome.begins_with("RamiC")):
		return
	if m == 18.0:      # l'acqua ferma porta gia' il suo dato (quanto si e' lontani dal centro)
		var ma: PackedFloat32Array = d["mt"]
		for i in range(v0, (d["v"] as PackedVector3Array).size()):
			ma[i * 4 + 3] = W3DBuilder.DISEGNO + m
		d["mt"] = ma
		return
	var vv: PackedVector3Array = d["v"]
	var mm: PackedFloat32Array = d["mt"]
	if vv.size() == v0:
		return
	var b := AABB(vv[v0], Vector3.ZERO)
	for i in range(v0, vv.size()):
		b = b.expand(vv[i])
	var c := b.get_center() - Vector3(0, b.size.y * (0.35 if m == 13.0 else 0.12), 0)
	var h := (b.size * 0.5).max(Vector3(0.05, 0.05, 0.05))
	for i in range(v0, vv.size()):
		if mm[i * 4 + 3] != W3DBuilder.DISEGNO:
			continue
		var n := ((vv[i] - c) / h).normalized()
		n = (n + Vector3(vv[i].x, 0.6, vv[i].z).normalized() * 0.45).normalized()      # un po' anche della chioma intera
		var su := clampf((vv[i].y - b.position.y) / maxf(b.size.y, 0.01), 0.0, 1.0)
		if m == 13.0 and mm[i * 4 + 1] == 1.0:
			su = mm[i * 4 + 2]      # nei pini: quanto si e' lungo il ramo
		if m < 14.0 and mm[i * 4 + 1] == 1.0:      # la lunghezza della direzione dice quanto si e' di lato nella fronda
			n *= 1.0 + 0.4 * (mm[i * 4] + 1.001)
		mm[i * 4] = n.x
		mm[i * 4 + 1] = n.y
		mm[i * 4 + 2] = n.z
		mm[i * 4 + 3] = W3DBuilder.DISEGNO + m + su * 0.8 - 0.4      # coi decimali: quanto si e' alti nella massa
	d["mt"] = mm


## la pozza sotto le palafitte e' un poligono (FabbricaOggetti._pozza): con la grafica nuova diventa acqua ferma (18), con la
## riva che esce dal rumore. Gli anelli si riconoscono dalla quota: orlo 0.004, riva 0.026, acqua 0.03, centro 0.032, riflessi 0.042
static func _acqua_sotto(d: Dictionary, v0: int) -> void:
	var vv: PackedVector3Array = d["v"]
	var mm: PackedFloat32Array = d["mt"]
	for i in range(v0, vv.size()):
		var y := vv[i].y
		var e := 1.05 if y < 0.015 else 0.86 if y < 0.028 else 0.76 if y < 0.0312 else 0.0 if y < 0.037 else 3.0
		mm[i * 4] = e
		mm[i * 4 + 1] = 0.0
		mm[i * 4 + 2] = 0.0
		mm[i * 4 + 3] = W3DBuilder.DISEGNO + 18.0
	d["mt"] = mm


static func _raccogli(n: Node, xf: Transform3D, d: Dictionary, is_root: bool) -> void:
	var x := xf
	if is_root:
		d["palafitta"] = str(n.name).begins_with("Palafitta")
		for q: String in FRONDE:
			if str(n.name).begins_with(q):
				d["pianta"] = true
		for q: String in PIETRE:
			if str(n.name).begins_with(q):
				d["pietra"] = true
	if n is Node3D:
		if not (n as Node3D).visible:
			return
		if not is_root:
			x = xf * (n as Node3D).transform
	if str(n.name).begins_with("Tegole") and "--senzategole" in OS.get_cmdline_user_args():      # solo per misurare quanto pesano
		return
	if n is Marker3D:
		d["segni"][str(n.name)] = x.origin
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var v0 := (d["v"] as PackedVector3Array).size()
		_pezzo(n as MeshInstance3D, x, d)
		_fronda(str(n.name), d, v0)
		_stoffa(str(n.name), d, v0)
		_fiammella(str(n.name), d, v0)
		if d.get("palafitta", false) and (str(n.name).begins_with("Riva") or str(n.name).begins_with("Acqua")):
			_acqua_sotto(d, v0)
		(d["pezzi"] as Array).append([str(n.name), v0, (d["v"] as PackedVector3Array).size()])
	for ch in n.get_children():
		_raccogli(ch, x, d, false)


## i quattro numeri per vertice: i primi tre sono una direzione e girano con l'oggetto
static func _segni_girati(pm: PackedFloat32Array, b: Basis) -> PackedFloat32Array:
	if b == Basis.IDENTITY:
		return pm
	var nm := pm.duplicate()
	var rigida := b.orthonormalized()
	for i in range(0, pm.size(), 4):
		var g := Vector3(pm[i], pm[i + 1], pm[i + 2])
		if g != Vector3.ZERO:
			g = (rigida if pm[i + 3] > 26.5 else b) * g      # nelle fronde anche la lunghezza e' un dato
			nm[i] = g.x
			nm[i + 1] = g.y
			nm[i + 2] = g.z
	return nm


static func _pezzo(mi: MeshInstance3D, x: Transform3D, d: Dictionary) -> void:
	var tinta := Color(1, 1, 1)
	var propria := false        # forma di Godot senza colori nei vertici: prende il colore del materiale
	var m := mi.material_override
	if m == null and mi.mesh.get_surface_count() > 0:
		m = mi.mesh.surface_get_material(0)
	if m is StandardMaterial3D:
		tinta = (m as StandardMaterial3D).albedo_color
	var vv: PackedVector3Array = d["v"]
	var cc: PackedColorArray = d["c"]
	var mm: PackedFloat32Array = d["mt"]
	for s in mi.mesh.get_surface_count():
		var a := mi.mesh.surface_get_arrays(s)
		var pv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var pc: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var pm := PackedFloat32Array()
		var cu: Variant = a[Mesh.ARRAY_CUSTOM0]
		if cu is PackedFloat32Array:
			pm = cu
		elif cu is PackedByteArray:
			pm = (cu as PackedByteArray).to_float32_array()
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		propria = pc.size() != pv.size()
		# via veloce: colori nei vertici, niente indici ne' tinta: si copia tutto in blocco
		if not propria and idx.is_empty() and tinta.r == 1.0 and tinta.g == 1.0 and tinta.b == 1.0 and pm.size() == pv.size() * 4:
			vv.append_array(x * pv)
			cc.append_array(pc)
			mm.append_array(pm if x.basis == Basis.IDENTITY else _segni_girati(pm, x.basis))
			continue
		var order := idx if idx.size() > 0 else PackedInt32Array(range(pv.size()))
		for k in order.size():
			var i := order[k]
			vv.append(x * pv[i])
			var col := tinta if propria else pc[i] * Color(tinta.r, tinta.g, tinta.b, 1.0)
			if propria:
				col.a = 1.0
			cc.append(col)
			if pm.size() >= (i + 1) * 4:
				var g := x.basis * Vector3(pm[i * 4], pm[i * 4 + 1], pm[i * 4 + 2])
				mm.append_array(PackedFloat32Array([g.x, g.y, g.z, pm[i * 4 + 3]]))
			else:
				mm.append_array(PackedFloat32Array([0, 0, 0, W3DBuilder.DISEGNO]))
	d["v"] = vv
	d["c"] = cc
	d["mt"] = mm


# ------------------------------------------------------------------ varianti nuove dal codice
static func w3d() -> W3D:
	if _w3d == null:
		_w3d = (load("res://scripts/w3d.gd") as GDScript).new() as W3D
	return _w3d


## costruisce col codice una variante del tipo (seme) e la salva come scena nuova; da' il percorso ("" se non riesce)
static func nuova_variante(tipo: String, seme: int) -> String:
	var o := W3DBuilder.new()
	o.parti_on = true
	if EDIFICI.has(tipo):
		costruttore_mondo(o)
	o.rn.seed = seme
	var r := RandomNumberGenerator.new()
	r.seed = seme
	var cols: Array = []
	var lamps: Array = []
	if not _genera(tipo, o, r, cols, lamps):
		return ""
	if o.parti.is_empty():       # l'oggetto non dice i suoi pezzi: uno per primitiva
		o = W3DBuilder.new()
		o.parti_on = true
		o.auto_parti = true
		if EDIFICI.has(tipo):
			costruttore_mondo(o)
		o.rn.seed = seme
		r.seed = seme
		cols.clear()
		lamps.clear()
		_genera(tipo, o, r, cols, lamps)
	if o.v.is_empty():
		return ""
	var n := 1
	while ResourceLoader.exists(DIR + tipo + "/%s_%d.tscn" % [tipo, n]):
		n += 1
	var path := DIR + tipo + "/%s_%d.tscn" % [tipo, n]
	var root := scena_da(o, tipo, cols, lamps)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR + tipo))
	var ps := PackedScene.new()
	var err := ps.pack(root)
	if err == OK:
		err = ResourceSaver.save(ps, path)
	root.free()
	return path if err == OK else ""


## il codice che costruisce il tipo, nell'origine e senza rotazione
static func _genera(tipo: String, o: W3DBuilder, r: RandomNumberGenerator, cols: Array, lamps: Array) -> bool:
	if FabbricaEdifici.TIPI.has(tipo):      # le forme rifatte il 23 dic
		if GRANDI.values().has(tipo):
			var ts := W3DBig.loot_spot(str(GRANDI.find_key(tipo)))
			o.meta["segni"] = {"Tesoro": Vector3(ts.x, 0.0, ts.y)}
		return FabbricaEdifici.costruisci(tipo, o, r, cols, lamps)
	if FabbricaOggetti.TIPI.has(tipo):
		return FabbricaOggetti.costruisci(tipo, o, r, cols, lamps)
	var t := Transform3D.IDENTITY
	var p := Vector2.ZERO
	var w := w3d()
	spento = true
	var ok := true
	match tipo:
		"quercia": W3DStructs._oak_codice(o, t, p, r, cols)
		"pino": W3DStructs._pine_codice(o, t, p, r, cols, false)
		"abete_innevato": W3DStructs._pine_codice(o, t, p, r, cols, true)
		"cipresso": W3DStructs._cypress_codice(o, t, p, r, cols)
		"salice": W3DStructs._willow_codice(o, t, p, r, cols)
		"albero_bruciato": W3DStructs._charred_codice(o, t, p, r, cols)
		"albero_secco": w._dead_tree_codice(o, p, r, cols)
		"cespuglio": w._bush_codice(o, p, r, cols)
		"masso": w._masso_d(o, r, cols)
		"tronco_caduto": w._fallen_log(o, p, r)
		"barile": w._barrel(o, p, r, cols)
		"cassa": w._crate(o, p, r, cols)
		"fieno": w._hay(o, p, r, cols)
		"legnaia": w._woodpile(o, p, 0.0, r, cols)
		"carro": w._cart(o, p, 0.0, r, cols)
		"panca": w._bench(o, p, 0.0, r, cols)
		"cartello": w._sign(o, p, 0.0, r, cols)
		"spaventapasseri": w._scarecrow(o, p, r, cols)
		"pozzo": w._well(o, p, r, cols)
		"forca": w._gallows(o, p, r, cols)
		"pira": w._pyre(o, p, r, cols, lamps)
		"lampione": w._lamp_post(o, p, lamps, cols)
		"palo_recinto": w._palo_recinto_d(o, r)
		"lastra": w._lastra_d(o, r)
		"assi_recinto":
			w._assi_recinto_d(o, r)
			cols.append(["b", Vector2.ZERO, Vector2(0.8, 0.15), 0.0])
		"cappella": w._chapel_codice(o, p, 0.0, r, cols, lamps)
		"campo_di_grano": w._wheat_field(o, p, 0.0, r, cols)
		"mausoleo": w._mausoleum_codice(o, p, 0.0, r, cols, lamps)
		"casa":
			var info: Dictionary
			if forma_casa != "":      # fase 3: forme nuove (CaseCampioni), stesse misure in meta
				info = CaseCampioni.costruisci(o, forma_casa, Transform3D.IDENTITY, int(r.seed), lamps)
			else:
				info = w._house_corpo(o, p, 0.0, r, lamps, int(r.seed) + 977)
			info.erase("t")
			o.meta["casa"] = info
			cols.append(["b", Vector2.ZERO, Vector2(float(info["w"]) * 0.5 + 0.4, float(info["d"]) * 0.5 + 0.4), 0.0])
		_:
			if InterniPezzi.TIPI.has(tipo):
				ok = InterniPezzi.build(tipo, o, r, cols, lamps)
			elif PrigionePezzi.TIPI.has(tipo):
				ok = PrigionePezzi.build(tipo, o, r, cols, lamps)
			elif TOMBE.any(func(x: Array) -> bool: return x[1] == tipo):
				w._tomba_d(o, tipo, r, cols, lamps)
			elif GRANDI.values().has(tipo):
				var kk := str(GRANDI.find_key(tipo))
				W3DBig.build(kk, o, p, 0.0, r, cols, lamps)
				var sp := W3DBig.loot_spot(kk)
				o.meta["segni"] = {"Tesoro": Vector3(sp.x, 0.0, sp.y)}
			elif STRUTTURE.values().has(tipo):
				W3DStructs.build(str(STRUTTURE.find_key(tipo)), o, p, 0.0, r, cols, lamps)
			else:
				ok = false
	spento = false
	return ok


## i pezzi del costruttore (W3DBuilder.parte) come nodi: ognuno col perno alla sua base
static func scena_da(o: W3DBuilder, tipo: String, cols: Array, lamps: Array) -> Node3D:
	var root := Node3D.new()
	root.name = tipo.capitalize().replace(" ", "")
	root.set_meta("cols", cols)
	root.set_meta("lamps", lamps)
	if not o.smokes.is_empty():
		root.set_meta("fumi", o.smokes.duplicate())
	for k in o.meta:
		if k == "segni":
			for nome in o.meta[k]:       # segnaposto (il tesoro delle grandi strutture): si spostano in Godot
				var mk := Marker3D.new()
				mk.name = str(nome)
				mk.position = o.meta[k][nome]
				root.add_child(mk)
				mk.owner = root
		else:
			root.set_meta(k, o.meta[k])
	var parti: Array = o.parti.duplicate()
	if parti.is_empty() or int(parti[0][1]) > 0:
		parti.push_front(["corpo", 0])
	var mt := o.mats()
	var conta := {}
	for nome in parti:
		conta[nome[0]] = int(conta.get(nome[0], 0)) + 1
	var visti := {}
	for k in parti.size():
		var v0 := int(parti[k][1])
		var v1 := int(parti[k + 1][1]) if k + 1 < parti.size() else o.v.size()
		if v1 <= v0:
			continue
		var nome := str(parti[k][0])
		visti[nome] = int(visti.get(nome, 0)) + 1
		var nn := nome.capitalize().replace(" ", "")
		if int(conta[nome]) > 1:
			nn += str(visti[nome])
		var lo := Vector3.INF
		var hi := -Vector3.INF
		for i in range(v0, v1):
			lo = lo.min(o.v[i])
			hi = hi.max(o.v[i])
		var perno := Vector3((lo.x + hi.x) * 0.5, lo.y, (lo.z + hi.z) * 0.5)
		var pv := PackedVector3Array()
		var pc := PackedColorArray()
		var pm := PackedFloat32Array()
		for i in range(v0, v1):
			pv.append(o.v[i] - perno)
			pc.append(o.c[i])
			pm.append_array(PackedFloat32Array([mt[i * 4], mt[i * 4 + 1], mt[i * 4 + 2], mt[i * 4 + 3]]))
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = pv
		arrays[Mesh.ARRAY_COLOR] = pc
		arrays[Mesh.ARRAY_CUSTOM0] = pm
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		var mi := MeshInstance3D.new()
		mi.name = nn
		mi.mesh = am
		mi.position = perno
		var prev := StandardMaterial3D.new()        # nell'editor: i colori dei vertici; il suo colore tinge il pezzo
		prev.vertex_color_use_as_albedo = true
		prev.roughness = 1.0
		mi.material_override = prev
		root.add_child(mi)
		mi.owner = root
	return root
