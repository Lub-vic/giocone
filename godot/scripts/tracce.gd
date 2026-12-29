class_name Tracce
extends RefCounted
## I SEGNI NEL SUOLO del mondo aperto (grafica nuova): orme, sangue, erba pestata, terra bruciata. Non sono adesivi: e' una
## mappa di pochi metri attorno all'eroe che lo shader del suolo (w3d_ground.gdshader) e quello dell'erba leggono mentre
## disegnano, cosi' ogni segno ha la grana, i pixel, la luce e la tinta del terreno che ha sotto.
## La mappa gira su se stessa (coordinate modulo LATO): camminando si cancellano solo le strisce che entrano in vista.
## Canali: R orma (quanto e' affondato), G sangue, B erba piegata, A bruciato.

const LATO := 40              # celle coperte
const FITTA := 12             # punti per cella, come la grana del suolo
const N := LATO * FITTA
const OGNI := 0.10            # secondi fra due invii alla scheda video
const VOLANO := ["bat", "harpy", "wraith", "gargoyle", "occhio", "ghost", "spirit", "will", "drone", "ufo"]
const SENZA_SANGUE := ["skel", "wraith", "ghost", "spirit", "gargoyle", "golem", "robot", "drone", "tronco", "ent"]

static var tex: ImageTexture = null
static var img: Image = null
static var _centro := Vector2i(1 << 20, 0)
static var _sporca := false
static var _t := 0.0
static var _ultimo := -9.0
static var _segni: Array = []      # {c canale, q punti, v valori, t scadenza, k passo, vita}
static var dentro := false
static var _passi := {}            # id -> [ultimo punto, lato]


static func pronta() -> bool:
	return tex != null


## quanto e' gia' bruciato il suolo in quel punto (0..1)
static func bruciato(p: Vector2) -> float:
	if img == null or not _dentro(p):
		return 0.0
	return img.get_pixel(posmod(int(floorf(p.x * FITTA)), N), posmod(int(floorf(p.y * FITTA)), N)).a


static func azzera() -> void:
	_segni.clear()
	_passi.clear()
	_centro = Vector2i(1 << 20, 0)
	if img != null:
		img.fill(Color(0, 0, 0, 0))
		_sporca = true


static func giro(sk: W3DSkin, dt: float) -> void:
	if img == null:
		img = Image.create_empty(N, N, false, Image.FORMAT_RGBA8)
		tex = ImageTexture.create_from_image(img)
	_t += dt
	dentro = not sk.world_on
	_sposta(Vector2i((sk.pos / 2.0).floor()) * 2)
	for m: ShaderMaterial in [sk.mat_ground, Materia.erba.material_override if Materia.erba != null else null]:
		if m != null and m.get_shader_parameter("tracce") != tex:
			m.set_shader_parameter("tracce", tex)
			m.set_shader_parameter("tracce_lato", float(LATO))
	_cammina(sk)
	_svanisci()
	if _sporca and _t - _ultimo >= OGNI:
		tex.update(img)
		_sporca = false
		_ultimo = _t


static func _sposta(c: Vector2i) -> void:
	if c == _centro:
		return
	var d := c - _centro
	if absi(d.x) >= LATO or absi(d.y) >= LATO:
		img.fill(Color(0, 0, 0, 0))
		_segni.clear()
		_passi.clear()
	else:
		var me := LATO / 2
		for i in absi(d.x):      # le colonne nuove
			var x := (_centro.x + me + i) if d.x > 0 else (_centro.x - me - 1 - i)
			img.fill_rect(Rect2i(posmod(x, LATO) * FITTA, 0, FITTA, N), Color(0, 0, 0, 0))
		for i in absi(d.y):
			var y := (_centro.y + me + i) if d.y > 0 else (_centro.y - me - 1 - i)
			img.fill_rect(Rect2i(0, posmod(y, LATO) * FITTA, N, FITTA), Color(0, 0, 0, 0))
	_centro = c
	_sporca = true


static func _dentro(p: Vector2) -> bool:
	var d := (p - Vector2(_centro)).abs()
	return maxf(d.x, d.y) < LATO * 0.5 - 1.0


## un segno ovale: centro, mezzi assi (in celle), direzione dell'asse lungo, canale, forza, quanto dura
static func segno(p: Vector2, lungo: float, largo: float, dir: Vector2, canale: int, forza: float, vita: float) -> void:
	if img == null or not _dentro(p):
		return
	var ra := maxf(lungo, largo) + 1.0 / FITTA
	var pt := PackedInt32Array()
	var va := PackedFloat32Array()
	var a := Vector2i(((p - Vector2(ra, ra)) * FITTA).floor())
	var b := Vector2i(((p + Vector2(ra, ra)) * FITTA).ceil())
	var tr := dir.orthogonal()
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			var q := (Vector2(x + 0.5, y + 0.5) / FITTA) - p
			var d := Vector2(q.dot(dir) / lungo, q.dot(tr) / largo).length()
			if d >= 1.25:
				continue
			var f := forza * clampf((1.25 - d) / 0.55, 0.0, 1.0)
			var tx := posmod(x, N)
			var ty := posmod(y, N)
			var c := img.get_pixel(tx, ty)
			if c[canale] < f:
				c[canale] = f
				img.set_pixel(tx, ty, c)
				pt.append(ty * N + tx)
				va.append(f)
	if pt.is_empty():
		return
	_sporca = true
	_segni.append({"c": canale, "q": pt, "v": va, "t": _t + vita * 0.4, "k": 4, "vita": vita})
	if _segni.size() > 900:
		_segni.pop_front()


## i segni si consumano a gradini, i piu' vecchi per primi; uno fresco sopra uno vecchio non si tocca
static func _svanisci() -> void:
	var fatti := 0
	var i := 0
	while i < _segni.size() and fatti < 10:
		var s: Dictionary = _segni[i]
		if float(s["t"]) > _t:
			i += 1
			continue
		fatti += 1
		var ca: int = s["c"]
		var k: int = s["k"]
		var pt: PackedInt32Array = s["q"]
		var va: PackedFloat32Array = s["v"]
		for j in pt.size():
			var tx := pt[j] % N
			var ty := pt[j] / N
			var c := img.get_pixel(tx, ty)
			if c[ca] <= va[j] * k * 0.25 + 0.01:
				c[ca] = va[j] * (k - 1) * 0.25
				img.set_pixel(tx, ty, c)
		_sporca = true
		s["k"] = k - 1
		if k <= 1:
			_segni.remove_at(i)
		else:
			s["t"] = _t + float(s["vita"]) * 0.15
			i += 1


# ------------------------------------------------------------------ chi cammina
static func _cammina(sk: W3DSkin) -> void:
	var gm: Node = sk.gm
	_passo(gm.player, sk.pos, 1.0, true)
	for lst: Array in [gm.enemies, gm.villagers, gm.critters]:
		for e: Variant in lst:
			if not is_instance_valid(e) or not e is Node2D:
				continue
			var p: Vector2 = (e as Node2D).position / 16.0
			if not _dentro(p):
				continue
			var kind := str(e.get("kind"))
			if VOLANO.any(func(q: String) -> bool: return kind.contains(q)):
				continue
			_passo(e, p, 1.35 if e.get("champ") == true else (0.6 if lst == gm.critters else 0.95), false)


static func _passo(e: Object, p: Vector2, misura: float, eroe: bool) -> void:
	var id := e.get_instance_id()
	if not _passi.has(id):
		_passi[id] = [p, 1.0]
		if _passi.size() > 160:
			_passi.clear()
		return
	var u: Array = _passi[id]
	var d: Vector2 = p - (u[0] as Vector2)
	var l := d.length()
	if l > 4.0:      # un salto, un teletrasporto
		u[0] = p
		return
	if l < 0.62 * misura:
		return
	var dir := d / l
	u[0] = p
	u[1] = -float(u[1])
	var piede: Vector2 = p + dir.orthogonal() * float(u[1]) * 0.15 * misura
	segno(piede, 0.19 * misura, 0.090 * misura, dir, 0, 0.95, 70.0)      # la suola, e dietro il tacco
	segno(piede - dir * 0.20 * misura, 0.080 * misura, 0.075 * misura, dir, 0, 0.95, 70.0)
	segno(p, 0.42 * misura, 0.34 * misura, dir, 2, 0.95 if eroe else 0.7, 7.0)
	if dentro:      # sulla pietra: chi pesta il sangue se lo porta dietro per qualche passo
		var c := img.get_pixel(posmod(int(floorf(p.x * FITTA)), N), posmod(int(floorf(p.y * FITTA)), N))
		var sotto: float = c.g
		if u.size() < 3:
			u.append(0.0)
		if sotto > 0.6 and float(u[2]) <= 0.0:
			u[2] = 1.0
		elif float(u[2]) > 0.0:
			segno(piede, 0.16 * misura, 0.075 * misura, dir, 1, 0.55 + 0.35 * float(u[2]), 60.0)
			u[2] = float(u[2]) - 0.17


## il sangue di un colpo: qualche goccia allungata nel verso del colpo; alla morte si allarga sotto il corpo
static func sangue(px: Vector2, dir: Vector2, kind: String, morto := false) -> void:
	if img == null or not Materia.accesa or SENZA_SANGUE.any(func(q: String) -> bool: return kind.contains(q)):
		return
	var p := px / 16.0
	var d := dir.normalized() if dir.length() > 0.01 else Vector2.from_angle(randf() * TAU)
	if morto:
		for i in 4:
			segno(p + Vector2.from_angle(randf() * TAU) * randf() * 0.26, randf_range(0.20, 0.34), randf_range(0.15, 0.24), Vector2.from_angle(randf() * TAU), 1, 0.95, 200.0)
	for i in (2 if not morto else 3):
		var l := randf_range(0.25, 0.95)
		var v := d.rotated(randf_range(-0.45, 0.45))
		segno(p + v * l, randf_range(0.07, 0.15), randf_range(0.035, 0.06), v, 1, randf_range(0.7, 0.95), 120.0)


## terra smossa dove cade qualcosa di pesante
static func botta(p: Vector2, ra: float) -> void:
	segno(p, ra, ra * 0.7, Vector2.from_angle(randf() * TAU), 0, 0.75, 80.0)
	segno(p, ra * 1.3, ra * 1.1, Vector2.RIGHT, 2, 0.9, 25.0)
