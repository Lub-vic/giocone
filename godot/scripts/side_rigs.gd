class_name SideRigs
extends RefCounted
## FIGURE SNODATE DELLO SCORRIMENTO LATERALE, come nel mockup approvato (tools/mockup_movimenti.html): gambe con il
## ginocchio e il piede che resta fermo dove appoggia, ali che battono VERSO chi guarda con la punta in ritardo, due
## lupi (snodato e d'ombra). Tutto a cubi, nello stesso cubo dei modelli del gioco. Coordinate di una figura, in cubi:
## x avanti, y su (0 = suolo), z di fianco.

const V := 0.0625 * 0.95 * 2.0       # lato di un cubo: W3D.TD_VOX * W3D.TD_STEP
const MAX_CUBES := 460
## la luce del gioco schiarisce i colori: i lupi vanno scuriti per tornare cupi come nel mockup
const TONE := {"wolf": 0.6, "wolf_shadow": 0.6, "ogre": 0.7, "troll": 0.76, "campanaro": 0.84}
const MAX_HZ := 2.7                  # passi al secondo oltre i quali una figura sgambetta
## grandezza di ogni figura rispetto al cubo
const SIZE := {"zombie": 0.9, "ghoul": 0.9, "skeleton": 0.9, "skeleton_rags": 0.9, "skel_archer": 0.9, "knight_fallen": 1.0,
		"cultist": 0.95, "wraith": 1.0, "wolf": 0.74, "wolf_shadow": 0.74, "spider": 0.78, "bat": 0.68, "crow": 0.68,
		"harpy": 0.78, "gargoyle": 0.88,
		"goblin": 0.86, "goblin_archer": 0.86, "goblin_shaman": 0.86, "kobold": 0.76, "orc": 1.0, "troll": 1.2, "ogre": 1.3,
		"lizardman": 0.95, "berserker": 1.02, "vampire": 1.05, "abomination": 1.22, "imp": 0.74, "villager_a": 0.86,
		"villager_b": 0.84, "villager_c": 0.84, "smith": 0.9, "guard": 0.92, "monk": 0.86, "summoner": 1.0, "reaper": 1.05,
		"frost_mage": 1.0, "plague_doc": 1.0, "rat": 0.55, "deer": 0.9, "rabbit": 0.55, "fox": 0.66, "ooze": 0.85, "toad": 0.7,
		"wisp": 0.72, "campanaro": 1.45}
const FLY_HIGH := {"bat": 0.85, "crow": 1.0, "harpy": 1.05, "gargoyle": 1.1}      # dove sta il corpo, in celle
const WINGS := {
	"bat": {"cols": 13, "span": 13.0, "rate": 3.4, "lag": 0.2, "mid": 0.12, "amp": 0.95, "glide": 0.28, "sweep": 3.6, "bob": 0.9},
	"crow": {"cols": 13, "span": 13.5, "rate": 2.5, "lag": 0.16, "mid": 0.08, "amp": 0.82, "glide": 0.16, "sweep": 4.6, "bob": 0.8},
	"harpy": {"cols": 14, "span": 15.0, "rate": 1.9, "lag": 0.17, "mid": 0.14, "amp": 0.85, "glide": 0.2, "sweep": 5.0, "bob": 1.15},
	"gargoyle": {"cols": 13, "span": 14.0, "rate": 1.4, "lag": 0.19, "mid": 0.2, "amp": 0.8, "glide": 0.32, "sweep": 4.0, "bob": 1.0},
}

## CHI CAMMINA SU DUE GAMBE oltre a scheletri, zombie, ghoul e cavaliere: colori dai disegni di standing_chars.py.
## "head" e "chest" fanno le masse a cubi; il resto dice cosa si porta addosso e cosa si impugna.
const FOLK := {
	"goblin": {"leg": "#526440", "boot": "#3a2a1c", "arm": "#76905a", "weapon": "sword", "blade": 5.5,
		"head": {"c": "#76905a", "eye": "#ffe030", "ears": "#76905a", "mouth": "#0a0806", "fangs": true}, "chest": {"c": "#4a3a2c"},
		"gait": {"hip": 6.6, "torso": 4.4, "lean": 0.3, "thigh": 3.5, "shin": 3.5, "stride": 6.0}},
	"goblin_archer": {"leg": "#526440", "boot": "#3a2a1c", "arm": "#76905a", "weapon": "bow", "quiver": "#5a4630",
		"head": {"c": "#76905a", "eye": "#ffe030", "ears": "#76905a", "mouth": "#0a0806", "fangs": true}, "chest": {"c": "#5a4a2c"},
		"gait": {"hip": 6.6, "torso": 4.4, "lean": 0.22, "thigh": 3.5, "shin": 3.5, "stride": 6.0}},
	"goblin_shaman": {"leg": "#526440", "boot": "#3a2a1c", "arm": "#76905a", "weapon": "staff", "skirt": "#4a3a2c", "ragged": true,
		"head": {"c": "#76905a", "eye": "#70f0b0", "ears": "#76905a", "mouth": "#0a0806", "feathers": true}, "chest": {"c": "#4a3a2c"},
		"gait": {"hip": 6.6, "torso": 4.4, "lean": 0.3, "thigh": 3.5, "shin": 3.5, "stride": 6.0}},
	"kobold": {"leg": "#6e4830", "boot": "#523624", "arm": "#8a5a3a", "weapon": "spear", "tail": "#75492f",
		"head": {"c": "#8a5a3a", "eye": "#ffd840", "snout": "#a66c46", "horns": "#e8e0cc"}, "chest": {"c": "#6a4a38"},
		"gait": {"hip": 6.4, "torso": 4.2, "lean": 0.34, "thigh": 3.4, "shin": 3.4, "stride": 6.4}},
	"orc": {"leg": "#3a332c", "boot": "#2a2622", "arm": "#6a8250", "weapon": "axe", "blade": 8.0, "shield": true, "shoulders": "#6a8250", "belt": "#2a2622",
		"head": {"c": "#6a8250", "eye": "#ffe040", "mouth": "#0a0806", "fangs": true}, "chest": {"c": "#4a3a32", "front": "#7a7a6a", "r": [3.4, 4.1, 3.8]},
		"gait": {"hip": 8.6, "torso": 6.0, "lean": 0.2, "leg_w": 2.2, "arm_w": 2.0, "shoulder": 4.2, "stride": 7.2, "bob": 0.42}},
	"troll": {"leg": "#60684e", "boot": "#4e5440", "arm": "#808a68", "weapon": "club", "blade": 7.5, "shoulders": "#8a9472", "skirt": "#4a4030",
		"head": {"c": "#8a9472", "eye": "#ffe070", "mouth": "#2a1810", "fangs": true, "r": [2.8, 2.5, 2.7]}, "chest": {"c": "#808a68", "r": [4.2, 4.5, 4.4]},
		"gait": {"hip": 8.0, "torso": 6.4, "lean": 0.4, "head_fwd": 1.6, "leg_w": 2.8, "arm_w": 2.3, "shoulder": 4.8, "upper": 4.4, "fore": 4.4, "stride": 7.4, "bob": 0.55, "duty": 0.64}},
	"ogre": {"leg": "#84786a", "boot": "#6a5e50", "arm": "#b0a08a", "claws": false, "shoulders": "#b8a892", "skirt": "#6a5a48", "belt": "#4a3a2a",
		"head": {"c": "#b8a892", "eye": "#704040", "mouth": "#2a1810", "fangs": true, "r": [2.8, 2.5, 2.7]}, "chest": {"c": "#b0a08a", "r": [4.6, 4.6, 4.6]},
		"gait": {"hip": 7.8, "torso": 6.4, "lean": 0.28, "head_fwd": 1.3, "leg_w": 3.0, "arm_w": 2.6, "shoulder": 5.0, "upper": 4.4, "fore": 4.4, "stride": 7.0, "bob": 0.55, "duty": 0.66}},
	"lizardman": {"leg": "#4a6e4e", "boot": "#3d5a40", "arm": "#5e8a60", "weapon": "spear", "shield": true, "tail": "#4a6e4e",
		"head": {"c": "#5e8a60", "eye": "#ffe040", "snout": "#6a9a6c", "crest": "#a85860"}, "chest": {"c": "#507652", "front": "#a85860"},
		"gait": {"hip": 8.0, "torso": 5.4, "lean": 0.28, "stride": 7.0}},
	"berserker": {"leg": "#4a2e2a", "boot": "#3a2a2a", "arm": "#9a7a70", "weapon": "axe", "blade": 8.5, "shoulders": "#9a7a70", "skirt": "#5a2a28", "ragged": true,
		"head": {"c": "#9a7a70", "eye": "#ff5030", "hair": "#2a1c1c", "mouth": "#1a0808", "fangs": true}, "chest": {"c": "#7a3a38", "r": [3.2, 4.0, 3.6]},
		"gait": {"hip": 8.8, "torso": 5.8, "lean": 0.3, "leg_w": 2.1, "arm_w": 1.9, "shoulder": 4.0, "stride": 8.4, "lift": 2.2, "bob": 0.5}},
	"vampire": {"leg": "#1c1420", "boot": "#120c16", "arm": "#4a2430", "hand": "#d8d0d4", "weapon": "sword", "blade": 9.0, "cape": "#5a1c28", "shoulders": "#4a2430",
		"head": {"c": "#d8d0d4", "eye": "#ff3030", "hair": "#1a1018", "mouth": "#400810", "fangs": true, "collar": "#5a1c28"}, "chest": {"c": "#4a2430", "front": "#1c1420"},
		"gait": {"hip": 9.0, "torso": 5.8, "lean": 0.04, "bob": 0.18, "stride": 6.8}},
	"abomination": {"leg": "#6e5852", "boot": "#52423e", "arm": "#8a6e68", "claws": true, "reach": true,
		"head": {"c": "#9a7e76", "eye": "#ffd070", "mouth": "#2a1418", "fangs": true, "second": "#7e645e"}, "chest": {"c": "#8a6e68", "front": "#9c7c72", "r": [5.0, 5.2, 4.8]},
		"gait": {"hip": 6.2, "torso": 6.2, "lean": 0.34, "head_fwd": 1.2, "leg_w": 3.2, "arm_w": 2.6, "shoulder": 5.4, "upper": 4.6, "fore": 4.6, "thigh": 3.4, "shin": 3.4, "stride": 5.0, "bob": 0.7, "duty": 0.68}},
	"imp": {"leg": "#7e2a24", "boot": "#3a1a20", "arm": "#a8382e", "hand": "#d8d0b0", "claws": true, "tail": "#8a2e26", "wings": true,
		"head": {"c": "#a8382e", "eye": "#ffe060", "horns": "#d8d0b0", "mouth": "#200808", "fangs": true}, "chest": {"c": "#923028"},
		"gait": {"hip": 6.6, "torso": 4.0, "lean": 0.24, "leg_w": 1.3, "arm_w": 1.1, "thigh": 3.5, "shin": 3.5, "stride": 6.0}},
	"villager_a": {"leg": "#3c342c", "boot": "#241c16", "arm": "#7a5a3a", "hand": "#c8a080", "belt": "#3a2a1c",
		"head": {"c": "#c8a080", "eye": "#201810", "plain": true, "hair": "#4a3018", "hat": "#8a7444"}, "chest": {"c": "#6a5236"},
		"gait": {"bob": 0.28, "stride": 5.8}},
	"villager_b": {"leg": "#3c2c30", "boot": "#241c16", "arm": "#8a4a42", "hand": "#d0a888", "long_robe": true, "robe": "#6a3c44", "apron": "#c8bca0",
		"head": {"c": "#d0a888", "eye": "#201810", "plain": true, "hair": "#6a4022", "scarf": "#b09a78"}, "chest": {"c": "#8a4a42"},
		"gait": {"bob": 0.24, "stride": 5.2}},
	"villager_c": {"leg": "#3a3a44", "boot": "#241c16", "arm": "#55586a", "hand": "#c8a080", "skirt": "#4a4c5c", "weapon": "staff",
		"head": {"c": "#c8a080", "eye": "#201810", "plain": true, "hair": "#b8b4ac", "beard": "#c8c4bc"}, "chest": {"c": "#55586a"},
		"gait": {"bob": 0.24, "lean": 0.28, "stride": 4.8, "head_fwd": 0.8}},
	"smith": {"leg": "#34302e", "boot": "#1e1a18", "arm": "#b88a6a", "hand": "#b88a6a", "weapon": "hammer", "blade": 5.5, "apron": "#4a3020", "belt": "#2a1c12",
		"head": {"c": "#b88a6a", "eye": "#201810", "plain": true, "beard": "#3a2418"}, "chest": {"c": "#5a4438", "r": [3.2, 3.9, 3.5]},
		"gait": {"shoulder": 3.8, "arm_w": 1.9, "leg_w": 2.0, "stride": 6.0}},
	"guard": {"leg": "#4a4a54", "boot": "#2a2630", "arm": "#6a6a76", "hand": "#c8a080", "weapon": "spear", "shield": true, "skirt": "#33384e", "shoulders": "#8a8a96",
		"head": {"c": "#c8a080", "eye": "#201810", "plain": true, "helm": "#8a8a96"}, "chest": {"c": "#3a4058", "front": "#7a7a86"},
		"gait": {"stride": 6.6}},
	"monk": {"leg": "#3a2c20", "boot": "#241c16", "arm": "#6a5238", "hand": "#c8a080", "long_robe": true, "robe": "#5a4430", "belt": "#c8b890", "sleeves": true,
		"head": {"c": "#c8a080", "eye": "#201810", "plain": true, "hair": "#4a3820", "tonsure": true}, "chest": {"c": "#6a5238"},
		"gait": {"bob": 0.2, "stride": 4.8}},
}

## CHI VESTE LA TUNICA FINO A TERRA: [tunica, cappuccio, occhi, arma, globo del bastone]
const ROBED := {
	"cultist": ["#6a4a48", "#5a4040", "#ffd060", "dagger", ""],
	"wraith": ["#4a5a78", "#2a3048", "#a0f0ff", "scythe", ""],
	"summoner": ["#3a2850", "#4a3a5a", "#ff80d0", "staff", "#d8d0e0"],
	"reaper": ["#2a2430", "#3a3440", "#c0f0ff", "scythe", ""],
	"frost_mage": ["#2c3a58", "#3a3e50", "#80e8ff", "staff", "#b8e0ff"],
	"plague_doc": ["#242a24", "#303030", "#7ad0a0", "staff", "#4a8a50"],
}

## QUATTRO ZAMPE: mezza lunghezza e altezza delle zampe, dove sta il capo (avanti, in alto), la coda
const QUADS := {
	"rat": {"long": 4.0, "leg": 2.6, "wide": 1.6, "leg_w": 0.9, "stride": 3.6, "neck": Vector2(1.6, 0.2), "coat": "#7a6e70", "leg_col": "#8a7476",
		"paw": "#b08888", "tail": "#b08888", "tail_n": 6, "tail_len": 1.5, "tail_w": 0.8, "tail_from": 3.4, "ears": "#c09090", "eye": "#ff6070", "snout": "#9a8284"},
	"deer": {"long": 5.2, "leg": 7.6, "wide": 1.7, "leg_w": 1.1, "stride": 7.8, "neck": Vector2(1.6, 4.6), "coat": "#8a6038", "leg_col": "#6a4828",
		"paw": "#241810", "tail": "#d8ccb0", "tail_n": 2, "tail_len": 1.2, "tail_w": 1.4, "tail_from": 2.7, "ears": "#8a6038", "eye": "#201008", "snout": "#a8805a", "antlers": "#c8b890"},
	"rabbit": {"long": 2.8, "leg": 2.6, "wide": 1.5, "leg_w": 1.1, "stride": 5.0, "hop": true, "jump": 3.2, "neck": Vector2(1.3, 1.6), "coat": "#8a8078", "leg_col": "#7a7068",
		"paw": "#c8c0b4", "tail": "#e8e4dc", "tail_n": 1, "tail_len": 1.2, "tail_w": 2.2, "tail_from": 2.6, "ears": "#a89c92", "long_ears": true, "eye": "#201008", "snout": "#a89890"},
	"fox": {"long": 4.8, "leg": 4.4, "wide": 1.6, "leg_w": 1.2, "stride": 6.8, "neck": Vector2(1.8, 1.8), "coat": "#a8542a", "leg_col": "#3a2418",
		"paw": "#1e120c", "tail": "#b86030", "tail_end": "#e0d8c8", "tail_n": 5, "tail_len": 1.6, "tail_w": 2.4, "tail_from": 3.05, "ears": "#4a2414", "eye": "#ffb020", "snout": "#d8c8b0"},
}


static func has_kind(name_: String) -> bool:
	return FOLK.has(name_) or ROBED.has(name_) or QUADS.has(name_) or name_ in ["skeleton", "skel_archer", "zombie", "ghoul", "knight_fallen",
			"wolf", "spider", "bat", "crow", "harpy", "gargoyle", "ooze", "toad", "wisp", "campanaro", "occhio", "occhio_grosso", "teschio"]


## I PERSONAGGI DISEGNATI (scenes/personaggi) al posto delle figure a cubi, dove ce n'e' uno (5 dic): scorrimento
## laterale, scalata, cutscene. Il campanaro resta com'e'. Stessa grandezza che hanno nel mondo (W3DSkin.DISEGNO_SCALA).
const DISEGNO_PAESANI := {"villager_a": "contadino", "villager_b": "contadina", "villager_c": "anziano", "smith": "fabbro",
		"guard": "guardia", "monk": "monaco"}


static func disegno_di(sk: W3DSkin, name_: String) -> String:
	if sk == null or sk.char_mode != 3 or name_ == "campanaro":
		return ""
	var nm := ""
	if name_.begins_with("hero_"):
		nm = str(Disegni.CLASSI.get(str(sk.gm.player.cls), "eroe")) if sk.gm != null and sk.gm.player != null else "eroe"
	else:
		var k: String = {"wolf_shadow": "wolf", "skeleton_rags": "skeleton"}.get(name_, name_)
		nm = Disegni.scena_nemico(k)
		if nm == "":
			nm = str(DISEGNO_PAESANI.get(k, Disegni.ANIMALI.get(k, "")))
	if nm == "" or not ResourceLoader.exists("res://scenes/personaggi/%s.tscn" % nm):
		return ""
	return nm


## il nome della figura per un modello del gioco ("" = non ne ha una)
static func rig_for(model: String) -> String:
	if model in ["hero", "necro", "hunter", "cleric"]:
		return "hero_" + model
	return model if has_kind(model) else ""


static var _meshes := {}
static var _cube: ArrayMesh


## le figure che si possono esportare (quelle fatte con lo scheletro comune: busto, due braccia, due gambe)
static func exportable() -> Array:
	var out: Array = ["skeleton", "skeleton_rags", "skel_archer", "zombie", "ghoul", "knight_fallen", "hero_necro", "hero_hero", "hero_hunter", "hero_cleric"]
	for key: String in FOLK:
		out.append(key)
	return out


## i pezzi di una figura nella posa di partenza (ferma, in piedi): {pezzo: {frame, verts, colors}}
static func bind_parts(sk: W3DSkin, kind: String) -> Dictionary:
	var r := Rig.new()
	r.setup(sk, kind, false)
	r.capture = {}
	var s := {"x": 0.0, "t": 0.0, "face": 1.0, "state": "idle", "air": false, "aim": Vector2.RIGHT, "wind": 0.0, "strike": 0.0}
	if kind.begins_with("hero_"):
		s["weapon"] = "staff" if kind == "hero_necro" else "sword"
	r.drive(s)
	var out: Dictionary = r.capture
	r.free()
	return out


static func make(sk: W3DSkin, kind: String) -> Rig:
	var r := Rig.new()
	r.setup(sk, kind)
	sk.vp.add_child(r)
	return r


static func c(hex: String) -> Color:
	return Color.html(hex)


static func mul(col: Color, k: float) -> Color:
	return Color(clampf(col.r * k, 0.0, 1.0), clampf(col.g * k, 0.0, 1.0), clampf(col.b * k, 0.0, 1.0), col.a)


static func ease_s(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)


# ------------------------------------------------------------------ masse a cubi (teste, busti)
class Vox:
	var m := {}

	func put(p: Vector3i, col: Color) -> void:
		m[p] = col

	func ell(at: Vector3, r: Vector3, col: Color) -> Vox:
		for x in range(floori(at.x - r.x), floori(at.x + r.x) + 1):
			for y in range(floori(at.y - r.y), floori(at.y + r.y) + 1):
				for z in range(floori(at.z - r.z), floori(at.z + r.z) + 1):
					var n := (Vector3(x + 0.5, y + 0.5, z + 0.5) - at) / r
					var d := n.length_squared()
					if d <= 1.0:
						put(Vector3i(x, y, z), SideRigs.mul(col, 1.02 + 0.18 * (n.y * 0.75 + n.x * 0.2) - 0.1 * d))
		return self

	func box(x: int, y: int, z: int, w: int, h: int, d: int, col: Color) -> Vox:
		for i in w:
			for j in h:
				for k in d:
					put(Vector3i(x + i, y + j, z + k), col)
		return self

	## dipinge il cubo piu' esterno sui due fianchi (occhi, bocche); glow = acceso
	func paint(x: int, y: int, col: Color, glow := false) -> Vox:
		var tint := Color(col.r, col.g, col.b, 0.45 if glow else 1.0)
		for way in [1, -1]:
			for z in range(12, -13, -1):
				var k := Vector3i(x, y, z * way)
				if m.has(k):
					m[k] = tint
					break
		return self

	func mesh() -> ArrayMesh:
		var b := W3DBuilder.new()
		var s := SideRigs.V
		for k: Vector3i in m:
			var col: Color = m[k]
			var a := Vector3(k) * s
			var o := a + Vector3.ONE * s
			if not m.has(k + Vector3i(1, 0, 0)):
				b.quad(Vector3(o.x, a.y, a.z), Vector3(o.x, a.y, o.z), Vector3(o.x, o.y, o.z), Vector3(o.x, o.y, a.z), col)
			if not m.has(k + Vector3i(-1, 0, 0)):
				b.quad(Vector3(a.x, a.y, o.z), Vector3(a.x, a.y, a.z), Vector3(a.x, o.y, a.z), Vector3(a.x, o.y, o.z), col)
			if not m.has(k + Vector3i(0, 1, 0)):
				b.quad(Vector3(a.x, o.y, a.z), Vector3(o.x, o.y, a.z), Vector3(o.x, o.y, o.z), Vector3(a.x, o.y, o.z), col)
			if not m.has(k + Vector3i(0, -1, 0)):
				b.quad(Vector3(a.x, a.y, o.z), Vector3(o.x, a.y, o.z), Vector3(o.x, a.y, a.z), Vector3(a.x, a.y, a.z), col)
			if not m.has(k + Vector3i(0, 0, 1)):
				b.quad(Vector3(o.x, a.y, o.z), Vector3(a.x, a.y, o.z), Vector3(a.x, o.y, o.z), Vector3(o.x, o.y, o.z), col)
			if not m.has(k + Vector3i(0, 0, -1)):
				b.quad(Vector3(a.x, a.y, a.z), Vector3(o.x, a.y, a.z), Vector3(o.x, o.y, a.z), Vector3(a.x, o.y, a.z), col)
		return b.mesh()


## i cubi accesi (alfa < 1) restano come sono
static func toned(col: Color, k: float) -> Color:
	return col if col.a < 0.99 else mul(col, k)


## la faccia visibile sta anche davanti, non solo sui fianchi
static func _face(v: Vox, x: int, y: int, z: int, col: Color, glow := false) -> void:
	var tint := Color(col.r, col.g, col.b, 0.45 if glow else 1.0)
	for way in range(12, -13, -1):
		if v.m.has(Vector3i(way, y, z)):
			v.m[Vector3i(way, y, z)] = tint
			return
	v.m[Vector3i(x, y, z)] = tint


static func _folk_head(h: Dictionary) -> Vox:
	var r: Array = h.get("r", [3.1, 2.9, 3.0])
	var skin := c(h["c"])
	var v := Vox.new().ell(Vector3.ZERO, Vector3(r[0], r[1], r[2]), skin)
	var eye := c(h["eye"])
	var lit: bool = not h.get("plain", false)
	if h.has("snout"):
		v.box(2, -2, -1, 4, 2, 2, c(h["snout"]))
	if h.has("hair"):
		v.ell(Vector3(-0.8, 1.9, 0), Vector3(r[0] + 0.3, 1.8, r[2] + 0.4), c(h["hair"])).ell(Vector3(-1.9, -0.2, 0), Vector3(1.8, 2.8, r[2] + 0.3), c(h["hair"]))
	if h.get("tonsure", false):
		v.ell(Vector3(0, 3.0, 0), Vector3(1.8, 0.7, 1.8), skin)
	if h.has("scarf"):
		v.ell(Vector3(-0.6, 1.7, 0), Vector3(r[0] + 0.4, 2.0, r[2] + 0.5), c(h["scarf"])).box(-4, -3, -2, 2, 4, 4, mul(c(h["scarf"]), 0.85))
	if h.has("beard"):
		v.ell(Vector3(1.7, -2.4, 0), Vector3(1.9, 2.2, 2.5), c(h["beard"]))
	if h.has("helm"):
		v.ell(Vector3(-0.2, 1.8, 0), Vector3(r[0] + 0.5, 2.1, r[2] + 0.5), c(h["helm"])).box(-4, -1, -3, 2, 3, 6, mul(c(h["helm"]), 0.82))
		v.box(2, 0, 0, 2, 2, 1, mul(c(h["helm"]), 1.1))
	if h.has("hat"):
		v.ell(Vector3(0, 2.8, 0), Vector3(5.0, 0.7, 5.0), c(h["hat"])).ell(Vector3(0, 3.9, 0), Vector3(2.6, 1.5, 2.6), mul(c(h["hat"]), 0.9))
	if h.has("ears"):
		for way: int in [-1, 1]:
			for i in 4:
				v.put(Vector3i(-1 - i / 2, i / 2, way * (3 + i)), mul(c(h["ears"]), 1.0 - i * 0.05))
	if h.has("horns"):
		for z: int in [-3, 2]:
			for i in 4:
				v.put(Vector3i(-i / 2, 3 + i, z), c(h["horns"]))
	if h.has("crest"):
		for i in 5:
			v.box(-i, 3 - i / 2, -1, 1, 2, 2, c(h["crest"]))
	if h.has("feathers"):
		var tints := ["#c04838", "#d8a838", "#c04838", "#2a8a6a", "#d8a838"]
		for i in 5:
			v.box(-2, 3, -3 + i, 1, 3 + 2 - absi(i - 2), 1, c(tints[i]))
	if h.has("collar"):
		for z: int in [-4, 3]:
			v.box(-3, -3, z, 2, 6, 1, c(h["collar"]))
		v.box(-4, -3, -3, 1, 5, 6, c(h["collar"]))
	if h.has("second"):      # l'abominio ha una seconda testa cresciuta di lato
		v.ell(Vector3(-0.6, 2.2, 3.4), Vector3(2.4, 2.2, 2.2), c(h["second"]))
		_face(v, 2, 3, 3, c("#ffd070"), true)
	for z: int in [-2, 1]:
		_face(v, 2, 0, z, eye, lit)
	if h.has("mouth"):
		for z in range(-2, 2):
			var tooth: bool = h.get("fangs", false) and (z == -2 or z == 1)
			_face(v, 2, -2, z, c("#e8e0cc") if tooth else c(h["mouth"]))
	return v


static func _folk_chest(f: Dictionary) -> Vox:
	var spec: Dictionary = f["chest"]
	var r: Array = spec.get("r", [2.8, 3.7, 3.0])
	var top: float = float((f.get("gait", {}) as Dictionary).get("torso", 5.4))
	var v := Vox.new().ell(Vector3(0, top * 0.58, 0), Vector3(r[0], r[1] * top / 5.8 + 0.2, r[2]), c(spec["c"]))
	if spec.has("front"):
		v.ell(Vector3(r[0] * 0.55, top * 0.68, 0), Vector3(r[0] * 0.7, r[1] * 0.62, r[2] * 0.82), c(spec["front"]))
	return v


static func _robe_head(who: String) -> Vox:
	var row: Array = ROBED[who]
	var v := _hood(c(row[1]), c(row[2]))
	for z: int in [-2, 1]:
		_face(v, 2, -1, z, c(row[2]), true)
	if who == "plague_doc":      # il cappello a tesa larga e il becco
		v.ell(Vector3(0, 2.9, 0), Vector3(5.2, 0.7, 5.2), c("#161616")).ell(Vector3(0, 4.2, 0), Vector3(2.6, 1.7, 2.6), c("#1c1c1c"))
		v.box(3, -3, -1, 3, 2, 2, c("#d8d0b8")).box(6, -4, -1, 2, 1, 2, c("#c0b89c"))
	if who in ["summoner", "reaper"]:
		for i in 5:
			v.box(-3 + i, 3 + (1 if i % 2 == 0 else 0), -3 + i, 1, 2, 1, c("#8a7ac0" if who == "summoner" else "#c8c4b4"))
	return v


static func _quad_part(q: Dictionary, head: bool) -> Vox:
	var coat := c(q["coat"])
	var v := Vox.new()
	if not head:
		var long: float = q["long"]
		v.ell(Vector3.ZERO, Vector3(long, 2.3 + long * 0.12, float(q["wide"]) + 0.8), coat)
		v.ell(Vector3(long * 0.45, 0.3, 0), Vector3(long * 0.62, 2.4 + long * 0.14, float(q["wide"]) + 1.0), mul(coat, 1.08))
		v.ell(Vector3(0, -1.4, 0), Vector3(long * 0.8, 1.3, float(q["wide"]) + 0.2), c(q["snout"]))
		return v
	v.ell(Vector3.ZERO, Vector3(2.4, 2.1, 2.0), mul(coat, 1.1)).box(1, -2, -1, 3, 2, 2, c(q["snout"])).box(3, -1, -1, 1, 1, 2, c("#14101a"))
	for z: int in [-2, 1]:
		var tall := 5 if q.get("long_ears", false) else 2
		v.box(-1, 2, z, 1, tall, 1, c(q["ears"]))
		_face(v, 2, 0, z, c(q["eye"]), str(q["eye"]).begins_with("#ff"))
	if q.has("antlers"):
		for z: int in [-3, 2]:
			for i in 6:
				v.put(Vector3i(-1 - i / 3, 2 + i, z - (1 if (i > 2 and z < 0) else 0) + (1 if (i > 2 and z > 0) else 0)), c(q["antlers"]))
			v.put(Vector3i(0, 5, z), c(q["antlers"]))
			v.put(Vector3i(1, 6, z), c(q["antlers"]))
	return v


static func vox_mesh(key: String, tone := 1.0) -> ArrayMesh:
	var id := "%s %.2f" % [key, tone]
	if not _meshes.has(id):
		var v := _build_vox(key)
		for k in v.m:
			v.m[k] = toned(v.m[k], tone)
		_meshes[id] = v.mesh()
	return _meshes[id]


static func _hood(col: Color, eye: Color) -> Vox:
	var v := Vox.new().ell(Vector3.ZERO, Vector3(3.4, 3.2, 3.4), col).ell(Vector3(-1.6, 2.4, 0), Vector3(2, 2, 2), mul(col, 0.9))
	for y in range(-2, 1):
		for x in range(1, 4):
			v.paint(x, y, c("#06040a"))
	return v.paint(2, -1, eye, true)


static func _build_vox(key: String) -> Vox:
	var v := Vox.new()
	var bone := c("#c0bca6")
	if key.begins_with("fh:"):
		return _folk_head(FOLK[key.substr(3)]["head"])
	if key.begins_with("ft:"):
		return _folk_chest(FOLK[key.substr(3)])
	if key.begins_with("rh:"):
		return _robe_head(key.substr(3))
	if key.begins_with("qb:") or key.begins_with("qh:"):
		return _quad_part(QUADS[key.substr(3)], key.begins_with("qh:"))
	match key:
		"ooze_base":
			v.ell(Vector3(0, 2.2, 0), Vector3(6.4, 3.4, 5.4), c("#7a4a50")).ell(Vector3(2.6, 3.4, 0.5), Vector3(3.0, 2.8, 3.0), c("#6a4048"))
		"ooze_top":
			v.ell(Vector3(0, 1.0, 0), Vector3(3.8, 3.4, 3.6), c("#946068"))
			v.paint(3, 1, c("#ffe0e0"), true).paint(1, 2, c("#ffa0a0"), true).paint(3, -1, c("#2a1418"))
		"toad":
			v.ell(Vector3(-0.8, 0.4, 0), Vector3(4.6, 3.4, 4.4), c("#6a7a50")).ell(Vector3(2.8, 1.4, 0), Vector3(3.2, 2.6, 3.4), c("#76885a"))
			for z in [-3, 2]:
				v.ell(Vector3(3.2, 4.2, z + 0.5), Vector3(1.5, 1.5, 1.4), c("#8a9c68"))
			v.paint(3, 4, c("#ffe060"), true).paint(4, 0, c("#2a2418")).paint(5, 0, c("#2a2418"))
			for k in [Vector3i(-2, 3, 1), Vector3i(0, 3, -2), Vector3i(-4, 2, 0)]:
				v.put(k, c("#4a5638"))
		"wisp":
			v.ell(Vector3.ZERO, Vector3(3.4, 4.0, 3.4), Color(0.48, 0.62, 0.74, 0.82)).ell(Vector3(0.8, 1.0, 0), Vector3(2.4, 2.6, 2.4), Color(0.72, 0.86, 0.92, 0.6))
			v.paint(2, 1, c("#102030")).paint(2, 2, c("#102030")).paint(2, -1, c("#1a3040"))
		"skull":
			v.ell(Vector3.ZERO, Vector3(3.2, 3, 3), mul(bone, 1.08)).box(1, -4, -2, 2, 2, 4, mul(bone, 0.85))
			v.paint(1, 0, c("#0a0608")).paint(1, -1, c("#0a0608")).paint(2, 0, c("#ff6a50"), true).paint(1, -3, c("#0a0608"))
		"ribs":
			v.box(-1, 0, -1, 1, 6, 2, c("#767264"))
			for y in [1, 3, 5]:
				v.ell(Vector3(0.2, y + 0.5, 0), Vector3(2.8 if y == 5 else 2.5, 0.62, 3), c("#b4b09c"))
		"pelvis":
			v.ell(Vector3.ZERO, Vector3(2, 1.3, 2.4), c("#8e8a78"))
		"tabard":
			v.ell(Vector3(0, 3.2, 0), Vector3(2.7, 3.4, 3), c("#4a3a34")).box(-2, -1, -3, 4, 2, 6, c("#342622"))
		"ztorso":
			v.ell(Vector3(0, 3.3, 0), Vector3(2.8, 3.7, 2.8), c("#4a4e56")).ell(Vector3(1.6, 2.6, 0.6), Vector3(1.4, 1.7, 2), c("#6c7a5e"))
		"zhead":
			v.ell(Vector3.ZERO, Vector3(3.1, 2.9, 3), c("#7c8a6c"))
			v.paint(2, 0, c("#d8f080"), true).paint(2, -2, c("#301818")).paint(1, -2, c("#301818"))
		"gtorso":
			v.ell(Vector3(-0.8, 3.0, 0), Vector3(3.4, 3.6, 3.2), c("#74747a")).ell(Vector3(0.8, 1.6, 0), Vector3(2.4, 2.2, 2.6), c("#8c8c90"))
		"ghead":
			v.ell(Vector3.ZERO, Vector3(3.0, 2.6, 2.8), c("#8c8c90")).box(1, -3, -2, 2, 2, 4, c("#74747a"))
			v.paint(2, 0, c("#ffe070"), true).paint(2, -2, c("#e8e4d6")).paint(1, -2, c("#080808"))
		"khead":
			return _hood(c("#6a6a76"), c("#ff7040"))
		"ktorso":
			v.ell(Vector3(0, 3.4, 0), Vector3(3.2, 3.9, 3.4), c("#34303e")).ell(Vector3(1.4, 4, 0), Vector3(2.2, 2.6, 2.8), c("#6a6a76"))
		"cultist_head":
			return _hood(c("#5a4040"), c("#ffd060"))
		"wraith_head":
			return _hood(c("#2a3048"), c("#a0f0ff"))
		"hero_head":
			return _hood(c("#6e666e"), c("#ffc060"))
		"necro_head":
			return _hood(c("#55505e"), c("#60f0a0"))
		"hunter_head":
			return _hood(c("#585860"), c("#ffd070"))
		"cleric_head":
			return _hood(c("#c8c0a8"), c("#ffe090"))
		"hero_torso":
			v.ell(Vector3(0, 3.2, 0), Vector3(2.8, 3.7, 3), c("#2c2438"))
		"necro_torso":
			v.ell(Vector3(0, 3.2, 0), Vector3(2.8, 3.7, 3), c("#3a2656"))
		"hunter_torso":
			v.ell(Vector3(0, 3.2, 0), Vector3(2.8, 3.7, 3), c("#3c3c40"))
		"cleric_torso":
			v.ell(Vector3(0, 3.2, 0), Vector3(2.8, 3.7, 3), c("#d8d0b8"))
		"spider":
			v.ell(Vector3(-2.6, 0, 0), Vector3(4.2, 3.2, 3.8), c("#4a4658")).ell(Vector3(2.8, -0.6, 0), Vector3(2.6, 2.2, 2.6), c("#565266"))
			v.paint(4, 0, c("#ff4050"), true).paint(4, -1, c("#ff4050"), true)
		"wchest":
			v.ell(Vector3.ZERO, Vector3(4.2, 3.6, 3), c("#4c4a56")).ell(Vector3(1.4, -1.2, 0), Vector3(2.8, 2.8, 2.6), c("#585664"))
		"whips":
			v.ell(Vector3.ZERO, Vector3(3.6, 2.9, 2.6), c("#45434e"))
		"whead":
			v.ell(Vector3.ZERO, Vector3(2.7, 2.3, 2.5), c("#54525e")).box(1, -2, -1, 5, 2, 2, c("#62606c")).box(5, -1, -1, 1, 1, 2, c("#100c14"))
			v.box(-2, 2, -2, 2, 2, 1, c("#2c2a34")).box(-2, 2, 1, 2, 2, 1, c("#2c2a34")).paint(1, 0, c("#ffb030"), true)
		"wjaw":
			v.box(0, -1, -1, 4, 1, 2, c("#3a3842")).box(3, 0, -1, 1, 1, 2, c("#c8c0aa"))
		"smane":
			v.ell(Vector3.ZERO, Vector3(4.6, 3.8, 3.2), c("#221c2c"))
			for i in 5:
				v.box(-4 + i * 2, 2 + (1 if i < 3 else 0), -1, 1, 2 + (i % 2), 2, c("#17121f"))
		"shead":
			v.ell(Vector3.ZERO, Vector3(3, 2.4, 2.6), c("#2c2638")).box(1, -2, -1, 6, 2, 2, c("#363046"))
			v.box(-3, 2, -2, 2, 3, 1, c("#17121f")).box(-3, 2, 1, 2, 3, 1, c("#17121f"))
			v.paint(1, 0, c("#ff5028"), true).paint(2, 0, c("#ffb040"), true).paint(3, -2, c("#d8d0b8")).paint(5, -2, c("#d8d0b8"))
		"sjaw":
			v.box(0, -1, -1, 5, 1, 2, c("#1c1826")).box(4, 0, -1, 1, 1, 2, c("#d8d0b8")).box(2, 0, -1, 1, 1, 2, c("#d8d0b8"))
		"bat":
			var b := c("#33283a")
			v.ell(Vector3(-0.5, 0, 0), Vector3(4, 2.7, 2.4), b).ell(Vector3(4, 0.8, 0), Vector3(2.6, 2.4, 2.3), mul(b, 1.15)).box(6, 0, -1, 2, 2, 2, mul(b, 0.9))
			v.box(3, 3, -2, 1, 3, 1, c("#17101a")).box(3, 3, 1, 1, 3, 1, c("#17101a")).paint(5, 1, c("#ff3a24"), true).paint(7, 0, c("#d8d0c0"))
		"crow":
			var b := c("#1b1d26")
			v.ell(Vector3(-0.5, 0, 0), Vector3(4.6, 2.7, 2.5), b).ell(Vector3(4.4, 1.3, 0), Vector3(2.3, 2.2, 2), c("#2b3040"))
			v.box(6, 1, -1, 3, 2, 2, c("#6a6252")).box(8, 0, -1, 1, 1, 2, c("#4a4438")).paint(5, 2, c("#c83020"), true)
		"harpy":
			v.ell(Vector3(-1, 0, 0), Vector3(4.2, 2.9, 2.7), c("#332836")).ell(Vector3(2.4, 0.8, 0), Vector3(2.4, 2.5, 2.4), c("#3c2426"))
			v.ell(Vector3(5, 3.4, 0), Vector3(2.3, 2.4, 2.3), c("#8a8a7c")).ell(Vector3(3.9, 5, 0), Vector3(2.8, 1.8, 2.8), c("#141018"))
			v.box(7, 2, -1, 1, 2, 2, c("#74746a")).paint(6, 3, c("#e0b830"), true).paint(6, 2, c("#2a080c"))
		"gargoyle":
			var s := c("#55545c")
			v.ell(Vector3(-1.4, -0.4, 0), Vector3(4.2, 3, 3), s).ell(Vector3(1.8, 0.8, 0), Vector3(3.4, 3.4, 3.4), mul(s, 1.08))
			v.ell(Vector3(5.8, 3, 0), Vector3(2.7, 2.5, 2.6), s).box(7, 1, -2, 3, 2, 4, mul(s, 1.12)).box(7, 0, -2, 3, 1, 4, c("#37363e"))
			v.box(4, 5, -3, 2, 3, 1, c("#2a2830")).box(4, 5, 2, 2, 3, 1, c("#2a2830")).paint(7, 3, c("#ffa020"), true).paint(9, 0, c("#c8c0ac"))
		"camp_head":
			var cloth := c("#403047")
			v.ell(Vector3.ZERO, Vector3(4.3, 4.5, 4.1), cloth)
			v.ell(Vector3(-1.3, 2.7, 0), Vector3(3.5, 3.2, 3.5), mul(cloth, 0.88))
			# il cappuccio appuntito ricade all'indietro; la faccia e' un buco nero, non una maschera
			for i in 7:
				var w := maxi(1, 3 - i / 2)
				v.box(-2 - i / 2, 4 + i, -w, maxi(1, 4 - i / 2), 1, w * 2 + 1, mul(cloth, 0.94 - i * 0.035))
			for y in range(-3, 2):
				for z in range(-2, 3):
					_face(v, 4, y, z, c("#050308"))
			_face(v, 5, 0, -2, c("#ff8a28"), true)
			_face(v, 5, 0, 1, c("#ff8a28"), true)
			for z in [-1, 0, 1]:
				_face(v, 5, -2, z, c("#d77a32"), true)
		"camp_chest":
			var robe := c("#49324f")
			v.ell(Vector3(0, 3.8, 0), Vector3(5.2, 5.7, 5.5), robe)
			v.ell(Vector3(1.8, 5.2, 0), Vector3(4.5, 4.1, 5.2), mul(robe, 1.08))
			# macchie di umidita', crosta e vecchie cuciture sul petto
			for row in [[4, 7, -3, 2, 2, 2], [4, 2, 2, 2, 3, 2], [3, 0, -2, 2, 2, 3], [4, 6, 3, 1, 2, 1]]:
				v.box(row[0], row[1], row[2], row[3], row[4], row[5], c("#2b202f"))
		"camp_hand":
			v.ell(Vector3.ZERO, Vector3(2.4, 1.6, 2.5), c("#87818d"))
			v.box(-1, -1, -2, 3, 1, 4, c("#5c5562"))
		"camp_bell":
			var bronze := c("#8a5b27")
			for row in [[-3, 3.6], [-2, 3.0], [-1, 2.5], [0, 2.3], [1, 2.0], [2, 1.3]]:
				for x in range(-4, 4):
					for z in range(-4, 4):
						if Vector2(x + 0.5, z + 0.5).length() <= float(row[1]):
							v.put(Vector3i(x, row[0], z), mul(bronze, 0.85 + 0.08 * posmod(x + z, 3)))
			v.box(-1, 3, -1, 2, 1, 2, mul(bronze, 0.7)).box(1, -3, 1, 1, 2, 1, c("#211714"))
		"camp_clapper":
			v.ell(Vector3.ZERO, Vector3(3.2, 3.3, 3.2), c("#76501f"))
			v.ell(Vector3(0.7, 0.8, 0), Vector3(2.8, 2.2, 2.8), c("#a06b2c"))
			v.box(-3, -1, -3, 6, 1, 6, c("#b07a34")).box(2, -2, -1, 2, 2, 2, c("#2c1a12"))
	return v


static func cube_mesh() -> ArrayMesh:
	if _cube == null:
		var b := W3DBuilder.new()
		b.box(Transform3D.IDENTITY, Vector3.ONE * V, Color.WHITE, 0.0, 0)
		_cube = b.mesh()
	return _cube


# ------------------------------------------------------------------ gambe
## due ossa lunghe a e b dall'anca "h" al piede "t"; bend +1 ginocchio in avanti, -1 gomito all'indietro
static func ik(h: Vector3, t: Vector3, a: float, b: float, bend: float) -> Array:
	var d := Vector2(t.x - h.x, t.y - h.y)
	var span := clampf(d.length(), absf(a - b) + 0.01, a + b - 0.01)
	var base := d.angle()
	var open := acos(clampf((a * a + span * span - b * b) / (2.0 * a * span), -1.0, 1.0))
	var k := base + open * bend
	return [Vector3(h.x + cos(k) * a, h.y + sin(k) * a, h.z), Vector3(h.x + cos(base) * span, h.y + sin(base) * span, h.z)]


## dove sta il piede nel ciclo: per "duty" parte del tempo e' PIANTATO e arretra col terreno, poi si stacca
static func foot_path(p: float, stride: float, lift: float, duty: float) -> Dictionary:
	p = fposmod(p, 1.0)
	if p < duty:
		return {"x": stride * 0.5 - stride * p / duty, "y": 0.0, "air": 0.0, "u": p / duty}
	var u := (p - duty) / (1.0 - duty)
	return {"x": -stride * 0.5 + stride * ease_s(u), "y": lift * sin(PI * u), "air": sin(PI * u), "u": u}


# ------------------------------------------------------------------ una figura
class Rig:
	extends Node3D

	var kind := ""
	var holder := Node3D.new()
	var lean := Node3D.new()          # l'inclinazione per la vista dall'alto, a parte: il nodo della figura ruota solo su se stesso
	var mm := MultiMesh.new()
	var parts := {}
	var used := 0
	var shown := {}
	var clock := 0.0
	var phase := 0.0
	var speed := 0.0
	var last_x := INF
	var last_t := -1.0
	var wind := 0.0
	var strike := 0.0
	var dive := 0.0
	var crouch := 0.0
	var air_u := 0.0
	var air_from := 0.0
	var st := {}
	var mat: Material
	# i pezzi con un nome (testa, cosce, braccia, arma...): si possono esportare e sostituire (modelli.gd)
	var tag := ""                   # il pezzo che si sta disegnando; "" = parte che resta del gioco (stoffe, corde)
	var tag_frames := {}            # pezzo -> dove sta in questo fotogramma
	var custom := {}                # pezzo -> la maglia venuta dal file modificato
	var capture = null              # durante l'esportazione: pezzo -> [{xf, verts, colors}]
	var drawn: Node3D = null        # il personaggio disegnato, se ce l'ha (allora niente cubi)
	var drawn_ap: AnimationPlayer = null
	var drawn_atk := false
	var drawn_arma := ""
	var skin: W3DSkin = null
	var no_drawn := false           # figure con pose proprie (il Kilgore del rituale): restano a cubi

	func setup(sk: W3DSkin, name_: String, with_custom := true) -> void:
		kind = name_
		skin = sk
		var dn := SideRigs.disegno_di(sk, name_) if with_custom and not no_drawn else ""
		if dn != "":
			add_child(lean)
			lean.add_child(holder)
			drawn = sk.disegno_figura(dn)
			holder.add_child(drawn)
			holder.basis = Basis.from_scale(Vector3.ONE * W3DSkin.DISEGNO_SCALA)
			drawn_ap = drawn.find_child("Mosse", true, false) as AnimationPlayer
			return
		mat = sk.stand_material()
		add_child(lean)
		lean.add_child(holder)
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = SideRigs.cube_mesh()
		mm.instance_count = SideRigs.MAX_CUBES
		mm.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat
		mi.custom_aabb = AABB(Vector3(-7, -2, -7), Vector3(14, 14, 14)) if name_ == "campanaro" else AABB(Vector3(-4, -2, -4), Vector3(8, 8, 8))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		holder.add_child(mi)
		if with_custom and Modelli.has_file("fig_" + name_):
			_load_custom(sk)

	## i pezzi presi dal file modificato; quelli che nel file mancano restano disegnati dal gioco
	func _load_custom(sk: W3DSkin) -> void:
		var file := Modelli.load_parts("fig_" + kind)
		if file.is_empty():
			return
		var bind := SideRigs.bind_parts(sk, kind)
		for key: String in file:
			if not bind.has(key):
				continue
			var piece := MeshInstance3D.new()
			piece.mesh = Modelli.part_mesh(file[key], bind[key]["frame"])
			piece.material_override = mat
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			piece.visible = false
			holder.add_child(piece)
			custom[key] = piece

	## il primo elemento di un pezzo ne fissa la posizione. Vero = quel pezzo viene dal file: i cubi non si disegnano
	func _piece(xf: Transform3D) -> bool:
		if tag == "":
			return false
		if not tag_frames.has(tag):
			tag_frames[tag] = xf
			if custom.has(tag):
				(custom[tag] as MeshInstance3D).transform = xf
				(custom[tag] as MeshInstance3D).visible = true
		return custom.has(tag)

	## in esportazione: la geometria di un elemento, riportata nel sistema del suo pezzo
	func _record(mesh: Mesh, xf: Transform3D, tint: Variant) -> void:
		if capture == null or tag == "" or mesh.get_surface_count() == 0:
			return
		if not capture.has(tag):
			capture[tag] = {"frame": tag_frames[tag], "verts": PackedVector3Array(), "colors": PackedColorArray()}
		var a: Array = mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var index = a[Mesh.ARRAY_INDEX]
		var order: PackedInt32Array = index if index != null and (index as PackedInt32Array).size() > 0 else PackedInt32Array(range(verts.size()))
		var to: Transform3D = (capture[tag]["frame"] as Transform3D).affine_inverse() * xf
		var out_v: PackedVector3Array = capture[tag]["verts"]
		var out_c: PackedColorArray = capture[tag]["colors"]
		for i in order:
			out_v.append(to * verts[i])
			out_c.append(tint if tint != null else (a[Mesh.ARRAY_COLOR] as PackedColorArray)[i])
		capture[tag]["verts"] = out_v
		capture[tag]["colors"] = out_c

	## inclina di "angle" verso il basso dello schermo, comunque sia girata la figura. Si calcola ogni volta da capo:
	## sommarlo alla rotazione precedente la farebbe girare su se stessa
	func set_tilt(angle: float) -> void:
		var turn := basis.orthonormalized()
		lean.basis = turn.inverse() * Basis(Vector3.RIGHT, -angle) * turn

	## "s": x lungo la strada, t orologio, face +1/-1, state, e cio' che serve alla figura
	func drive(s: Dictionary) -> void:
		st = s
		if drawn != null:
			_drive_drawn(s)
			return
		var t: float = s.get("t", 0.0)
		var at: float = s.get("x", 0.0)
		var dt := clampf(t - last_t, 0.0, 0.1) if last_t >= 0.0 else 0.0
		var moved := absf(at - last_x) if last_x != INF else 0.0
		if moved > 1.5:
			moved = 0.0          # ricomparso altrove
		if dt > 0.0:
			speed = lerpf(speed, moved / dt, 1.0 - exp(-dt * 14.0))
		last_t = t
		last_x = at
		clock = t
		var state: String = s.get("state", "idle")
		# preavviso e scatto del colpo: il gioco dice lo stato, la figura ci arriva con la sua velocita'
		var want_wind := 1.0 if state in ["windup", "charge_up", "slam_up"] else 0.0
		var want_strike := 1.0 if state in ["swing", "charge"] else 0.0
		wind = move_toward(wind, want_wind, dt * (3.2 if want_wind > wind else 9.0))
		strike = move_toward(strike, want_strike, dt * (11.0 if want_strike > strike else 3.4))
		if s.has("wind"):
			wind = s["wind"]
			strike = s["strike"]
		crouch = move_toward(crouch, 1.0 if state == "windup" else 0.0, dt * 5.0)
		dive = move_toward(dive, 1.0 if state == "dive" else 0.0, dt * 5.0)
		var vh: float = s.get("vh", 0.0)
		if state == "leap":
			air_from = maxf(air_from, vh)
			air_u = clampf((air_from - vh) / maxf(air_from * 2.0, 0.1), 0.0, 1.0)
		else:
			air_from = 0.0
			air_u = 0.0
		if s.has("air_u"):
			air_u = s["air_u"]
		var face: float = s.get("face", 1.0)
		var size: float = SideRigs.SIZE.get(kind, 1.0)
		# rig x -> avanti (il -Z delle figure del gioco); girandosi si specchia, cosi' l'arma resta dalla parte di chi guarda
		holder.basis = Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(size, size, size * (1.0 if face >= 0.0 else -1.0)))
		used = 0
		shown.clear()
		tag = ""
		tag_frames.clear()
		_draw(dt, moved / maxf(size * SideRigs.V, 0.001))
		for piece_key: String in custom:
			if not tag_frames.has(piece_key):
				(custom[piece_key] as MeshInstance3D).visible = false
		mm.visible_instance_count = used
		for key: String in parts:
			(parts[key] as MeshInstance3D).visible = shown.has(key)

	## il personaggio disegnato: guarda gia' dove guarda il nodo (il -Z); qui solo quale mossa fa
	func _drive_drawn(s: Dictionary) -> void:
		var t: float = s.get("t", 0.0)
		var at: float = s.get("x", 0.0)
		var dt := clampf(t - last_t, 0.0, 0.1) if last_t >= 0.0 else 0.0
		var moved := absf(at - last_x) if last_x != INF else 0.0
		if moved > 1.5:
			moved = 0.0
		if dt > 0.0:
			speed = lerpf(speed, moved / dt, 1.0 - exp(-dt * 14.0))
		last_t = t
		last_x = at
		clock = t
		if drawn_ap == null:
			return
		var state: String = s.get("state", "idle")
		var atk := state in ["windup", "charge_up", "slam_up", "swing", "charge"] or float(s.get("wind", 0.0)) > 0.5 or float(s.get("strike", 0.0)) > 0.0
		var anim := "attacco"
		if kind.begins_with("hero_") and skin != null and skin.gm != null and skin.gm.player != null:
			var arma := "" if skin.gm.player.disarmed else Disegni.arma_di(str(skin.gm.player.weapon()["f"]))
			if arma != drawn_arma and (arma == "" or drawn.find_child("Arma_" + arma, true, false) != null):
				drawn_arma = arma
				for c in drawn.find_children("Arma_*", "Node3D", true, false):
					(c as Node3D).visible = c.name == "Arma_" + arma
			if drawn_ap.has_animation("attacco_" + drawn_arma):
				anim = "attacco_" + drawn_arma
		if atk and not drawn_atk:
			drawn_atk = true
			drawn_ap.play(anim)
			return
		if not atk:
			drawn_atk = false
		if drawn_ap.current_animation.begins_with("attacco") and drawn_ap.is_playing():
			return
		var want := "cammina" if speed > 0.25 and not bool(s.get("air", false)) else "fermo"
		if drawn_ap.current_animation != want:
			drawn_ap.play(want)

	## avanza il ciclo del passo di quanto si e' percorso, cosi' il piede a terra non scivola
	func _gait(dt: float, moved_vox: float, stride: float, duty: float) -> float:
		phase = fposmod(phase + minf(moved_vox / (stride / duty), SideRigs.MAX_HZ * dt), 1.0)
		return phase

	func box(at: Vector3, b: Basis, size: Vector3, col: Color) -> void:
		if tag != "":
			var replaced := _piece(Transform3D(b, at * SideRigs.V))
			_record(SideRigs.cube_mesh(), Transform3D(b * Basis.from_scale(size), at * SideRigs.V), SideRigs.toned(col, SideRigs.TONE.get(kind, 1.0)))
			if replaced:
				return
		if used >= SideRigs.MAX_CUBES:
			return
		mm.set_instance_transform(used, Transform3D(b * Basis.from_scale(size), at * SideRigs.V))
		mm.set_instance_color(used, SideRigs.toned(col, SideRigs.TONE.get(kind, 1.0)))
		used += 1

	func flat_box(at: Vector3, size: Vector3, col: Color) -> void:
		box(at, Basis.IDENTITY, size, col)

	## un osso fra due punti: cubi in fila; non si stira mai (la lunghezza la garantisce il ginocchio)
	func bone(a: Vector3, b: Vector3, w: float, col: Color, n := 0) -> void:
		var d := b - a
		var length := d.length()
		var turn := Basis(Vector3.BACK, atan2(d.y, d.x) - PI * 0.5) * Basis(Vector3.RIGHT, atan2(d.z, Vector2(d.x, d.y).length()))
		_piece(Transform3D(turn, a * SideRigs.V))      # il pezzo di un osso ruota attorno alla sua giuntura
		if n <= 0:
			n = maxi(1, int(round(length / (w * 1.15))))
		for i in n:
			box(a + d * ((i + 0.5) / n), turn, Vector3(w, length / n + 0.12, w), SideRigs.mul(col, 0.93 if i % 2 else 1.04))

	## una massa a cubi gia' costruita
	func vox(key: String, at: Vector3, b := Basis.IDENTITY) -> void:
		if tag != "":
			var xf := Transform3D(b, at * SideRigs.V)
			var replaced := _piece(xf)
			_record(SideRigs.vox_mesh(key, SideRigs.TONE.get(kind, 1.0)), xf, null)
			if replaced:
				return
		if not parts.has(key):
			var mi := MeshInstance3D.new()
			mi.mesh = SideRigs.vox_mesh(key, SideRigs.TONE.get(kind, 1.0))
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			holder.add_child(mi)
			parts[key] = mi
		(parts[key] as MeshInstance3D).transform = Transform3D(b, at * SideRigs.V)
		shown[key] = true

	static func rz(a: float) -> Basis:
		return Basis(Vector3.BACK, a)

	static func hx(hex: String) -> Color:
		return Color.html(hex)

	func _draw(dt: float, moved: float) -> void:
		if kind == "campanaro":
			_campanaro()
			return
		if kind.begins_with("hero_"):
			_hero(dt, moved)
			return
		if SideRigs.FOLK.has(kind):
			_folk(dt, moved)
			return
		if SideRigs.ROBED.has(kind):
			_robed()
			return
		if SideRigs.QUADS.has(kind):
			_quad(dt, moved)
			return
		match kind:
			"wolf":
				_wolf(dt, moved)
			"wolf_shadow":
				_shadow_wolf()
			"spider":
				_spider(dt, moved)
			"ooze":
				_ooze(dt, moved)
			"toad":
				_toad(dt, moved)
			"wisp":
				_wisp()
			"bat", "crow", "harpy", "gargoyle":
				_flyer()
			"zombie":
				_humanoid(_zombie_spec(), dt, moved)
			"ghoul":
				_humanoid(_ghoul_spec(), dt, moved)
			"knight_fallen":
				_humanoid(_knight_spec(), dt, moved)
			_:
				_humanoid(_skeleton_spec(), dt, moved)

	# -------------------------------------------------------------- misure e colori
	func _skeleton_spec() -> Dictionary:
		var d := {"stride": 6.8, "lift": 1.8, "duty": 0.6, "bob": 0.38, "hip": 8.5, "torso": 5.6, "lean": 0.1, "thigh": 4.6, "shin": 4.6,
				"leg_w": 1.25, "arm_w": 1.05, "shoulder": 3.0, "upper": 3.6, "fore": 3.6, "leg": hx("#bdb9a3"), "arm": hx("#bdb9a3"),
				"hand": hx("#d0ccb8"), "boot": hx("#8a8672"), "weapon": "sword", "blade": 8.0, "shield": true, "head": "skull", "body": "bones"}
		d["shin_col"] = d["leg"]
		if kind == "skeleton_rags":
			d.merge({"stride": 6.2, "lift": 1.4, "bob": 0.25, "leg_w": 1.7, "arm_w": 1.35, "leg": hx("#4e443c"), "shin_col": hx("#a9a592"),
					"boot": hx("#2c2622"), "body": "rags"}, true)
		if kind == "skel_archer":
			d.merge({"weapon": "bow", "shield": false}, true)
		return d

	func _zombie_spec() -> Dictionary:
		return {"stride": 5.6, "lift": 1.1, "duty": 0.64, "bob": 0.45, "hip": 7.6, "torso": 5.2, "lean": 0.34, "head_fwd": 0.7, "tilt": -0.16,
				"limp": true, "reach": true, "thigh": 4.1, "shin": 4.1, "leg_w": 1.7, "arm_w": 1.35, "shoulder": 3.2, "upper": 3.2,
				"fore": 3.4, "leg": hx("#34363e"), "shin_col": hx("#2c2e36"), "arm": hx("#7c8a6c"), "hand": hx("#8c9a7a"),
				"boot": hx("#222228"), "weapon": "", "shield": false, "head": "zhead", "body": "ztorso"}

	func _ghoul_spec() -> Dictionary:
		return {"stride": 7.0, "lift": 1.6, "duty": 0.55, "bob": 0.45, "hip": 6.4, "torso": 4.6, "lean": 0.78, "head_fwd": 1.4, "tilt": -0.5,
				"reach": true, "claws": true, "thigh": 4.0, "shin": 4.0, "leg_w": 1.6, "arm_w": 1.3, "shoulder": 3.4, "upper": 4.2,
				"fore": 4.2, "leg": hx("#66666e"), "shin_col": hx("#585860"), "arm": hx("#84848a"), "hand": hx("#dcd8c8"),
				"boot": hx("#4a4a52"), "weapon": "", "shield": false, "head": "ghead", "body": "gtorso"}

	func _knight_spec() -> Dictionary:
		return {"stride": 7.6, "lift": 1.4, "duty": 0.6, "bob": 0.3, "hip": 8.7, "torso": 6.0, "lean": 0.1, "thigh": 4.6, "shin": 4.6,
				"leg_w": 2.1, "arm_w": 1.8, "shoulder": 3.8, "upper": 3.6, "fore": 3.6, "leg": hx("#55555f"), "shin_col": hx("#64646e"),
				"boot": hx("#2a2630"), "arm": hx("#5c5c68"), "hand": hx("#8a7a70"), "weapon": "sword", "blade": 10.5, "shield": false,
				"head": "khead", "body": "knight"}

	## Kilgore nella veste della sua classe; il passo e' una corsa, perche' nel gioco va veloce
	func _hero(dt: float, moved: float) -> void:
		var who := kind.trim_prefix("hero_")
		# mantello, orlo della tunica, maniche, cordone: solo stoffa, Kilgore e' uno stregone e non porta armatura
		var look: Array = {"hero": ["#7a2e38", "#2c2438", "#3a2e48", "#c0a040"], "necro": ["#33204e", "#2a1c40", "#3a2656", "#8a7aa0"],
				"hunter": ["#3a4a30", "#2e2e34", "#3c3c40", "#8a6a3a"], "cleric": ["#c0a040", "#d8d0b8", "#d8d0b8", "#e8c858"]}.get(who, [])
		if look.is_empty():
			who = "hero"
			look = ["#7a2e38", "#2c2438", "#3a2e48", "#c0a040"]
		var d := {"stride": 10.6, "lift": 3.0, "duty": 0.4, "bob": 0.5, "hip": 7.9, "torso": 5.4, "lean": 0.2, "thigh": 4.6, "shin": 4.6,
				"leg_w": 1.7, "arm_w": 1.6, "sleeves": true, "shoulder": 3.0, "upper": 3.6, "fore": 3.6, "leg": hx("#2a2430"), "shin_col": hx("#2a2430"),
				"boot": hx("#1e1a22"), "arm": hx(look[2]), "hand": hx("#c8a080"), "weapon": str(st.get("weapon", "sword")), "blade": 8.5,
				"shield": false, "long_robe": true, "head": who + "_head", "body": "hero", "torso_key": who + "_torso", "cape": hx(look[0]),
				"hem": hx(look[1]), "belt": hx(look[3])}
		_humanoid(d, dt, moved)

	# -------------------------------------------------------------- umanoidi
	func _humanoid(d: Dictionary, dt: float, moved: float) -> void:
		var t := clock
		var jumping: bool = st.get("air", false)
		var walking := speed > 0.35 and not jumping
		var duty: float = d["duty"]
		var stride: float = d["stride"]
		var p := _gait(dt, moved, stride, duty) if walking else 0.12
		var rec := strike > 0.0 and str(st.get("state", "")) == "idle"
		var breathe := sin(t * 2.2) * 0.14
		var feet: Array = []
		for i in 2:
			var side := -1.0 if i else 1.0
			if jumping:
				feet.append({"x": -2.2 if i else 2.4, "y": 1.6 if i else 3.2, "air": 1.0, "u": 0.5, "side": side})
			elif walking:
				var limp: bool = d.get("limp", false) and i == 1
				var f := SideRigs.foot_path(p + (0.5 if i else 0.0), stride, 0.25 if limp else float(d["lift"]), 0.74 if limp else duty)
				f["side"] = side
				feet.append(f)
			else:
				feet.append({"x": (-2.0 if i else 2.2) + (strike * 2.6 if i == 0 else 0.0), "y": 0.0, "air": 0.0, "u": 0.5, "side": side})
		var bob: float = float(d["bob"]) * cos(2.0 * TAU * (p - duty * 0.5)) if walking else breathe
		var hip_y: float = float(d["hip"]) + bob - strike * 0.9 - wind * 0.3
		var hip := Vector3(strike * 1.5 - wind * 0.8, hip_y, 0)
		var lean: float = float(d["lean"]) + (0.05 * sin(TAU * 2.0 * p) if walking else 0.0) - wind * 0.3 + strike * 0.45
		var spine := rz(-lean)
		var torso: float = d["torso"]
		var up := func(v: Vector3) -> Vector3: return hip + spine * v
		var chest: Vector3 = up.call(Vector3(0, torso, 0))
		var thigh: float = d["thigh"]
		var shin: float = d["shin"]
		var leg_w: float = d["leg_w"]
		if d.get("long_robe", false):
			feet = []      # la tunica arriva a terra: gambe e piedi non si disegnano
		for f: Dictionary in feet:
			var side: float = f["side"]
			var root := Vector3(hip.x, hip.y, side * 1.7)
			var leg := SideRigs.ik(root, Vector3(f["x"], float(f["y"]) + 1.1, side * 1.7), thigh, shin, 1.0)
			var dim := 0.72 if side < 0.0 else 1.0
			var hand_side := "dietro" if side < 0.0 else "davanti"
			tag = "coscia_" + hand_side
			bone(root, leg[0], leg_w, SideRigs.mul(d["leg"], dim))
			flat_box(leg[0], Vector3.ONE * (leg_w + 0.35), SideRigs.mul(d["leg"], dim * 1.08))
			tag = "stinco_" + hand_side
			bone(leg[0], leg[1], leg_w * 0.9, SideRigs.mul(d["shin_col"], dim * 0.95))
			# il piede: di tacco quando si posa, di punta quando si stacca
			var tip := 0.0
			if walking:
				var u: float = f["u"]
				if float(f["air"]) <= 0.0 and u > 0.75:
					tip = -(u - 0.75) * 2.0
				elif float(f["air"]) > 0.0:
					tip = lerpf(-0.5, 0.3, u)
				elif u < 0.15:
					tip = (0.15 - u) * 2.0
			var fm := rz(tip)
			tag = "piede_" + hand_side
			box((leg[1] as Vector3) + fm * Vector3(0.9, -0.55, 0), fm, Vector3(3, 1.1, 1.7), SideRigs.mul(d["boot"], dim))
			tag = ""
		_arm(d, chest, -1.0, false, walking, p, breathe, rec)
		_torso(d, hip, spine, walking, p)
		var head_bob := 0.25 * cos(2.0 * TAU * (p - duty * 0.5 - 0.08)) if walking else 0.0
		var head: Vector3 = up.call(Vector3(0.5 + float(d.get("head_fwd", 0.0)), torso + 2.9, 0)) + Vector3(0, head_bob, 0)
		tag = "testa"
		vox(d["head"], head, rz(-lean * 0.4 - strike * 0.12 + float(d.get("tilt", 0.0))))
		tag = ""
		_arm(d, chest, 1.0, true, walking, p, breathe, rec)

	## un braccio: spalla, gomito, mano, e cio' che la mano impugna
	func _arm(d: Dictionary, chest: Vector3, side: float, front: bool, walking: bool, p: float, breathe: float, rec: bool) -> void:
		var sh := chest + Vector3(0, -0.7, side * float(d["shoulder"]))
		var dim := 0.72 if side < 0.0 else 1.0
		var weapon: String = d["weapon"]
		var ranged := weapon in ["bow", "staff", "gun"]
		var aim: Vector2 = st.get("aim", Vector2.RIGHT)
		var hand: Vector3
		if front:
			var rest := Vector3(5.4, -1.4 + 0.35 * sin(clock * 3.1), 0) if d.get("reach", false) else Vector3(2.4 + (-1.3 * sin(TAU * p) if walking else 0.0), -4.6 + breathe, 0)
			var v := rest
			if ranged:
				# l'arma da lontano si punta dove si mira
				var up_now := clampf(maxf(wind, strike), 0.0, 1.0)
				v = rest.lerp(Vector3(aim.x, aim.y, 0) * 6.4, up_now)
			elif wind > 0.0 or strike > 0.0:
				var high := Vector3(-2.6, 3.4, 0)
				var low := Vector3(6.2, -3.4, 0)
				v = rest.lerp(high, wind)
				if strike > 0.0:
					var from := rest if rec else high
					v = from.lerp(low, strike)
					if not rec and strike < 1.0:
						v += Vector3(sin(PI * strike) * 1.2, sin(PI * strike) * 3.2, 0)
			hand = sh + v
		else:
			var v := Vector3(4.4, -2.4 + 0.35 * sin(clock * 3.1 + 1.7), 0) if d.get("reach", false) else Vector3(0.8 + (1.9 * sin(TAU * p) if walking else 0.0), -5.2 - breathe, 0)
			if weapon == "bow" and wind > 0.0:
				v = v.lerp(Vector3(2.0, -0.6, side * -1.5), wind)      # l'altra mano tende la corda
			hand = sh + v + Vector3(strike * -2.0, wind * 1.5, 0)
		var a := SideRigs.ik(sh, hand, d["upper"], d["fore"], -1.0)
		var arm_w: float = d["arm_w"]
		var arm_side := "davanti" if front else "dietro"
		tag = "braccio_" + arm_side
		bone(sh, a[0], arm_w, SideRigs.mul(d["arm"], dim))
		tag = "avambraccio_" + arm_side
		bone(a[0], a[1], arm_w * 0.9, SideRigs.mul(d["arm"], dim * 0.94))
		var grip: Vector3 = a[1]
		if d.get("sleeves", false):      # la manica larga della tunica, che si apre al polso
			var elbow: Vector3 = a[0]
			bone(elbow.lerp(grip, 0.35), elbow.lerp(grip, 0.82), arm_w * 1.55, SideRigs.mul(d["arm"], dim * 1.08), 2)
		tag = "mano_" + arm_side
		flat_box(grip, Vector3.ONE * 1.3, SideRigs.mul(d["hand"], dim))
		if d.get("claws", false):
			for k in 3:
				box(grip + Vector3(1.0, -0.3 - k * 0.5, 0), rz(-0.35 - k * 0.25), Vector3(1.7, 0.4, 0.6), hx("#dcd8c8"))
		# l'arco resta del gioco: la corda si tende e cambia forma
		tag = "arma_" + weapon if front and weapon != "" and weapon != "bow" else ""
		if front:
			match weapon:
				"sword":
					var ang := 0.95
					if strike > 0.0:
						ang = lerpf(0.95 if rec else 2.5, -0.75, strike)
					elif wind > 0.0:
						ang = lerpf(0.95, 2.5, wind)
					var way := Vector3(cos(ang), sin(ang), 0)
					bone(grip, grip + way * float(d["blade"]), 0.75, hx("#b4b6c0"), 6)
					box(grip + way, rz(ang), Vector3(0.7, 2.8, 1), hx("#a88a3a"))
				"staff":
					var way := Vector3(0.62, 1.0, 0).normalized().lerp(Vector3(aim.x, aim.y, 0), maxf(wind, strike)).normalized()
					bone(grip - way * 5.0, grip + way * 5.2, 0.8, hx("#4a3624"), 8)
					flat_box(grip + way * 6.3, Vector3.ONE * 2.2, hx("#d8d2bc"))
					flat_box(grip + way * 6.3 + Vector3(0.8, 0.3, 1.0), Vector3.ONE * 0.8, Color(0.4, 1.0, 0.65, 0.4))
				"club", "axe", "hammer", "spear", "cleaver":
					_heavy_weapon(weapon, grip, d, rec)
				"bow":
					var bend := rz(aim.angle() * maxf(wind, strike))
					for i in range(-5, 6):
						var k := absf(i) / 5.0
						box(grip + bend * Vector3(1.0 - k * k * 2.6, i * 1.15, 0), bend * rz(i * 0.09), Vector3(0.8, 1.3, 0.8), hx("#7a5a38"))
					var pull := Vector3(-1.6 - wind * 2.8, 0, 0)
					for end: float in [-5.7, 5.7]:
						bone(grip + bend * Vector3(-1.6, end, 0), grip + bend * pull, 0.25, hx("#d8d0b8"), 3)
				"gun":
					var bend := rz(aim.angle() * maxf(wind, strike))
					box(grip + bend * Vector3(2.0, 0.5, 0), bend, Vector3(5.0, 1.4, 1.3), hx("#4a4c58"))
					box(grip + bend * Vector3(0.2, -0.7, 0), bend * rz(0.3), Vector3(1.2, 2.2, 1.1), hx("#3a2a1c"))
		elif d.get("shield", false):
			tag = "scudo"
			box(grip + Vector3(0.9, 0.6, side * 0.6), rz(0.08), Vector3(1.2, 5.6, 4.2), hx("#6e6248"))
		tag = ""

	## falde di stoffa: strisce appese alla vita, che seguono con un attimo di ritardo
	func _cloth(hip: Vector3, length: float, wide: float, col: Color, walking: bool, p: float, ragged: bool) -> void:
		for i in 8:
			var a := i / 8.0 * TAU
			var at := Vector3(hip.x + cos(a) * wide, hip.y + 0.6, hip.z + sin(a) * wide * 0.95)
			var long := length * ((1.0 if i % 2 else 0.68) if ragged else 1.0)
			var ang := 0.0
			for s in 3:
				ang += (0.09 * sin(TAU * p - s * 1.1 + i) - 0.06 if walking else 0.03 * sin(clock * 2.0 + i)) + cos(a) * 0.07
				var next := at + Vector3(sin(ang) * long / 3.0, -cos(ang) * long / 3.0, 0)
				box((at + next) * 0.5, rz(ang), Vector3(wide * 0.9, long / 3.0 + 0.35, wide * 0.82), SideRigs.mul(col, (1.05 - s * 0.09) * (0.9 if i % 2 else 1.0)))
				at = next

	## la tunica di Kilgore, dalla vita fino a terra: a ogni passo l'orlo ondeggia e resta un poco indietro
	func _long_robe(hip: Vector3, col: Color, walking: bool, p: float) -> void:
		var jumping: bool = st.get("air", false)
		var bottom := 1.6 if jumping else 0.0
		var top := hip.y + 0.8
		var tall := (top - bottom) / 9.0
		var trail := 2.8 if jumping else (1.9 if walking else 0.0)
		for i in 9:
			var k := i / 8.0
			var r := lerpf(4.2, 2.6, k)
			var wave := sin(TAU * p * 2.0 - i * 0.7) * 0.55 if walking else sin(clock * 2.0 - i * 0.5) * 0.15
			var x := hip.x * k + (wave - trail) * (1.0 - k)
			flat_box(Vector3(x, bottom + tall * (i + 0.5), 0), Vector3(r * 1.65, tall + 0.15, r * 1.6), SideRigs.mul(col, 0.62 if i == 0 else 0.84 + k * 0.28))


	func _torso(d: Dictionary, hip: Vector3, spine: Basis, walking: bool, p: float) -> void:
		var t := clock
		match str(d["body"]):
			"bones":
				tag = "bacino"
				vox("pelvis", hip, spine)
				tag = "costole"
				vox("ribs", hip + spine * Vector3(0, 0.2, 0), spine)
				tag = ""
			"rags":
				_cloth(hip, 6.0, 2.3, hx("#3c2c28"), walking, p, true)
				tag = "busto"
				vox("tabard", hip + spine * Vector3(0, 0.2, 0), spine)
				tag = "spallacci"
				box(hip + spine * Vector3(0, 3.4, -3.4), spine, Vector3(3, 2.4, 2.2), hx("#6a6a72"))
				box(hip + spine * Vector3(0, 5.4, 3.4), spine, Vector3(3.6, 2.4, 2.4), hx("#74747e"))
				tag = ""
			"ztorso", "gtorso":
				tag = "busto"
				vox(d["body"], hip, spine)
				tag = ""
			"folk":
				_folk_torso(hip, spine, walking, p)
			"knight":
				for s in 5:
					var sway := sin(TAU * p * 2.0 - s * 0.7) * 0.35 * s * 0.3 if walking else sin(t * 1.8 - s * 0.6) * 0.12 * s
					box(hip + spine * Vector3(-3.2, 5.6, 0) + Vector3(-s * 0.62 - (s * 0.5 if walking else 0.0) + sway, -s * 2.1, 0),
							rz(-0.22 - (0.2 if walking else 0.0)), Vector3(1, 2.5, 5.6 - (0.8 if s < 2 else 0.0)), SideRigs.mul(hx("#5a1c28"), 1.0 - s * 0.07))
				_cloth(hip, 4.4, 2.3, hx("#34303e"), walking, p, true)
				tag = "busto"
				vox("ktorso", hip, spine)
				tag = "spallacci"
				for z: float in [-4.0, 4.0]:
					box(hip + spine * Vector3(0, 5.8, z), spine, Vector3(4.2, 2.8, 2.6), hx("#767682"))
				tag = ""
			"hero":
				var fast: bool = walking or bool(st.get("air", false))
				for s in 6:
					var sway := sin(TAU * p * 2.0 - s * 0.8) * 0.12 * s if fast else sin(t * 1.8 - s * 0.6) * 0.08 * s
					box(hip + spine * Vector3(-3, 5.4, 0) + Vector3(-s * (1.25 if fast else 0.5), -s * (1.2 if fast else 1.85) + sway, 0),
							rz(-(0.75 if fast else 0.2)), Vector3(1.1, 2.5, 5.0 + s * 0.45), SideRigs.mul(d["cape"], 1.0 - s * 0.06))
				_long_robe(hip, d["hem"], walking, p)
				tag = "busto"
				vox(d["torso_key"], hip, spine)
				tag = "mantellina_e_cordone"
				box(hip + spine * Vector3(0, 0.6, 0), spine, Vector3(5.5, 0.8, 6.0), d["belt"])
				box(hip + spine * Vector3(2.7, -0.9, 0.8), spine * rz(0.12), Vector3(0.7, 2.6, 0.7), d["belt"])      # il capo del cordone
				box(hip + spine * Vector3(-0.4, 6.0, 0), spine, Vector3(5.6, 1.3, 6.6), d["cape"])                   # la mantellina
				tag = ""
				var droop := sin(t * 2.0) * 0.12 + (0.35 if fast else 0.0)
				for k in 3:      # la punta del cappuccio che ricade sulla schiena
					box(hip + spine * Vector3(-3.0 - k * 0.9, 10.0 - k * (1.3 - droop), 0), spine * rz(0.5), Vector3(1.8 - k * 0.4, 1.8 - k * 0.3, 2.6 - k * 0.7), SideRigs.mul(d["cape"], 1.05 - k * 0.1))

	# -------------------------------------------------------------- IL CAMPANARO: gigante snodato della vetta
	func _campanaro() -> void:
		var t := clock
		var state := str(st.get("boss_state", "sleep"))
		var bow := clampf(float(st.get("bow", 0.0)), 0.0, 1.0)
		var breathe := sin(t * 1.45) * 0.22
		var hip := Vector3(-bow * 1.8, 13.5 - bow * 3.2 + breathe, 0)
		var spine := rz(-0.2 - bow * 0.62)
		var up := func(v: Vector3) -> Vector3: return hip + spine * v
		var robe := hx("#3e2b46")
		# Il saio arriva a terra in falde pesanti e lerce, con l'orlo spezzato in punte irregolari.
		for i in 9:
			var k := i / 8.0
			var wide := lerpf(6.2, 3.9, k)
			var rag := 0.5 * sin(i * 4.7)
			flat_box(Vector3(-0.8 * (1.0 - k), 1.0 + i * 1.45, 0), Vector3(wide * 1.22, 1.7 + rag, wide * 1.52), SideRigs.mul(robe, 0.57 + k * 0.3))
		_cloth(hip, 12.4, 4.5, robe, false, 0.0, true)
		vox("camp_chest", hip, spine)
		# Spalle enormi e spioventi: la silhouette resta leggibile anche nella foschia della vetta.
		for side: float in [-1.0, 1.0]:
			var sh: Vector3 = up.call(Vector3(-0.2, 9.6, side * 5.9))
			box(sh, spine * rz(side * 0.08), Vector3(5.8, 4.4, 4.4), SideRigs.mul(hx("#513657"), 0.82 if side < 0.0 else 1.0))
			for tear in 3:
				box(sh + Vector3(-1.0 - tear * 0.5, -2.0 - tear * 1.1, side * (1.0 + tear * 0.35)), rz(-0.25), Vector3(1.1, 2.6, 1.5), hx("#302133"))
		# Catene trasversali e doppio giro alla cintura, con maglie alternate e tratti arrugginiti.
		for i in 15:
			var z := -5.6 + i * 0.8
			var p: Vector3 = up.call(Vector3(4.5, 8.8 - absf(z) * 0.32, z))
			box(p, spine * rz(0.78 if i % 2 else 0.0), Vector3(0.72, 1.15, 0.8), hx("#77717b") if i % 3 else hx("#4a4248"))
		for i2 in 13:
			var k2 := i2 / 12.0
			var p2: Vector3 = up.call(Vector3(4.7, 11.0 - k2 * 8.0, -5.0 + k2 * 10.0))
			box(p2, spine * rz(-0.55 + (0.7 if i2 % 2 else 0.0)), Vector3(0.7, 1.1, 0.75), hx("#8a858d") if i2 % 2 else hx("#514950"))
		for belt in 3:
			for j in 11:
				var z2 := -4.6 + j * 0.92
				box(up.call(Vector3(4.1, 1.5 + belt * 1.15 - 0.35 * cos(z2 * 0.45), z2)), spine, Vector3(0.65, 0.72, 0.8), hx("#66616a") if j % 2 else hx("#3d383f"))
		# La piccola campana sul petto e' bronzea, crepata e annerita dal fuoco.
		vox("camp_bell", up.call(Vector3(5.0, 4.7, 0)), spine * Basis.from_scale(Vector3.ONE * 0.72))
		var head: Vector3 = up.call(Vector3(1.1, 13.1, 0))
		vox("camp_head", head, spine * rz(0.08 + bow * 0.18))
		# Le braccia arrivano quasi a terra; durante le finestre utili seguono esattamente le regole del boss.
		for side2: float in [-1.0, 1.0]:
			var shoulder: Vector3 = up.call(Vector3(0.0, 9.3, side2 * 6.0))
			var rest := Vector3(7.0, 2.1 + breathe, side2 * 6.4)
			var grip := rest
			var active := is_equal_approx(side2, float(st.get("side", 1.0)))
			if state == "raise" and active:
				grip = rest.lerp(Vector3(9.0, 32.5, side2 * 5.0), clampf(float(st.get("lift", 0.0)), 0.0, 1.0))
			elif state == "down" and active:
				grip = Vector3(clampf(float(st.get("reach", 18.0)), 12.0, 28.0), 1.8, side2 * 3.0)
			elif state == "toll_tel" and side2 > 0.0:
				grip = rest.lerp(Vector3(8.0, 32.0, 5.0), clampf(float(st.get("lift", 0.0)), 0.0, 1.0))
			elif state == "toll" and side2 > 0.0:
				grip = Vector3(10.0, 8.0, 5.0)
			_camp_arm(shoulder, grip, side2, side2 > 0.0)

	func _camp_arm(shoulder: Vector3, grip: Vector3, side: float, clapper: bool) -> void:
		var dim := 0.74 if side < 0.0 else 1.0
		var arm := SideRigs.ik(shoulder, grip, 14.5, 14.5, -1.0)
		bone(shoulder, arm[0], 3.5, SideRigs.mul(hx("#46304d"), dim))
		# Maniche a brandelli sul braccio, fasce grigie e sporche sull'avambraccio.
		for i in 6:
			var a: Vector3 = (arm[0] as Vector3).lerp(arm[1], i / 6.0)
			var b: Vector3 = (arm[0] as Vector3).lerp(arm[1], (i + 1) / 6.0)
			bone(a, b, 2.9 if i < 2 else 2.5, SideRigs.mul(hx("#77717d") if i % 2 else hx("#514b55"), dim), 1)
		var wrist: Vector3 = arm[1]
		box(wrist, Basis.IDENTITY, Vector3(3.8, 2.2, 4.0), SideRigs.mul(hx("#39363e"), dim))
		box(wrist + Vector3(0, 0.7, 0), Basis.IDENTITY, Vector3(4.0, 0.65, 4.2), SideRigs.mul(hx("#85818a"), dim))
		vox("camp_hand", wrist + Vector3(0.7, -1.2, 0), Basis.from_scale(Vector3.ONE * 1.05))
		# Quattro dita lunghe, ossute e artigliate: non un semplice cubo al posto della mano.
		for finger in 4:
			var z := -1.8 + finger * 1.2
			var from := wrist + Vector3(1.5, -1.4, z)
			var knuckle := from + Vector3(1.2, -1.7 - 0.35 * (finger % 2), z * 0.1)
			var tip := knuckle + Vector3(0.8, -1.8, -z * 0.12)
			bone(from, knuckle, 0.78, SideRigs.mul(hx("#a19aa6"), dim), 1)
			bone(knuckle, tip, 0.62, SideRigs.mul(hx("#817986"), dim), 1)
			box(tip + Vector3(0.25, -0.4, 0), rz(-0.4), Vector3(0.65, 1.0, 0.65), hx("#c2b8ad"))
		if clapper:
			var end := wrist + Vector3(1.5, -8.5, 0)
			for link in 5:
				var p := wrist.lerp(end, (link + 0.5) / 5.0)
				box(p, rz(0.7 if link % 2 else 0.0), Vector3(0.75, 1.55, 0.8), hx("#6c635f") if link % 2 else hx("#413b3c"))
			vox("camp_clapper", end + Vector3(0, -2.0, 0), Basis.from_scale(Vector3.ONE * 1.05))

	# -------------------------------------------------------------- in tunica fino a terra: niente gambe, scivolano
	func _robed() -> void:
		var t := clock
		var move := speed > 0.35
		var ghost := kind == "wraith"
		var look: Array = SideRigs.ROBED[kind]
		var bob := sin(t * (4.2 if move else 2.0)) * (0.25 if move else 0.15)
		var col := hx(look[0])
		for y in 11:
			var k := y / 10.0
			var r := lerpf(4.6 if not ghost else 4.0, 2.7, k)
			var wave := sin(t * 6.0 - y * 0.7) * (1.0 - k) * 0.55 if move else sin(t * 2.0 - y * 0.5) * (1.0 - k) * (0.5 if ghost else 0.18)
			var x := wave - ((1.0 - k) * 1.7 if move else 0.0) + strike * k * 1.8 - wind * k * 1.1
			if ghost and y < 3:
				r *= 0.45 + y * 0.2      # lo spettro finisce in brandelli
			flat_box(Vector3(x, y + 0.7 + bob * k, 0), Vector3(r * 1.75, 1.12, r * 1.7), SideRigs.mul(col, 0.55 if y < 2 else 0.85 + k * 0.25))
		var sh := Vector3(0.6 + strike * 1.8 - wind * 1.1, 10.0 + bob, 0)
		var hand := sh + Vector3(lerpf(3.4, -1.6, wind) + strike * 3.6, lerpf(-3.0, 3.4, wind) - strike * 0.5, 3.6)
		var from := sh + Vector3(0, 0, 3)
		var a := SideRigs.ik(from, hand, 3.2, 3.2, -1.0)
		bone(from, a[0], 1.8, SideRigs.mul(col, 1.1))
		bone(a[0], a[1], 1.6, col)
		var grip: Vector3 = a[1]
		flat_box(grip, Vector3.ONE * 1.3, hx("#8a8a80"))
		var ang := lerpf(lerpf(1.2, 2.3, wind), -0.2, strike)
		var way := Vector3(cos(ang), sin(ang), 0)
		if look[3] == "staff":
			var tall := Vector3(0.58, 1.0, 0).normalized().lerp(Vector3(1.0, 0.2, 0), strike).normalized()
			bone(grip - tall * 7.0, grip + tall * 6.0, 0.75, hx("#4a3624"), 9)
			var orb := hx(look[4])
			flat_box(grip + tall * 7.4, Vector3.ONE * (2.4 + wind * 1.2), Color(orb.r, orb.g, orb.b, 0.6 - wind * 0.3))
		elif look[3] == "scythe":      # la falce
			bone(grip - way * 5.0, grip + way * 8.0, 0.75, hx("#4a3a2c"), 8)
			for i in 7:
				flat_box(grip + way * 8.0 + Vector3(1.0 + i * 0.9, -float(i * i) * 0.12, 0), Vector3(1.0, 1.5 if i < 4 else 1.0, 0.6), hx("#e0e4ec"))
		else:
			bone(grip, grip + way * 4.6, 0.75, hx("#c0c0c8"), 4)
		vox("rh:" + kind, Vector3(sh.x + 0.2, 13.9 + bob, 0), rz(-strike * 0.2 + wind * 0.14))

	# -------------------------------------------------------------- ragno: quattro zampe a terra, quattro in aria
	func _spider(dt: float, moved: float) -> void:
		var t := clock
		var state: String = st.get("state", "idle")
		var hang := state == "hang"
		var jump := state in ["drop", "leap"]
		var move := speed > 0.35 and not jump and not hang
		var p := _gait(dt, moved, 3.4, 0.6) if move else 0.0
		var rear := wind
		var lunge := maxf(strike, 1.0 if state == "leap" else 0.0)
		var y := 5.2 + (sin(p * TAU * 2.0) * 0.18 if move else sin(t * 2.4) * 0.12) + rear * 1.6
		for side: float in [-1.0, 1.0]:
			for i in 4:
				var reach: float = [6.6, 3.0, -2.2, -6.4][i]
				var off := float((i + (0 if side > 0.0 else 1)) % 2) * 0.5
				var f := SideRigs.foot_path(p + off + i * 0.04, 3.4, 2.1, 0.6) if move else {"x": 0.0, "y": 0.0}
				var front := rear if i == 0 else 0.0
				var foot := Vector3(reach + float(f["x"]) + front * 1.2 + (lunge * 3.0 if i == 0 else 0.0), float(f["y"]) + front * 6.5, side * (7.2 - absf(i - 1.5) * 0.5))
				if hang or jump:      # per aria le zampe si raccolgono
					foot = Vector3(reach * 0.55 + sin(t * 3.0 + i) * 0.3, 2.2 + (1.6 if hang else 0.0), side * 5.0)
				var root := Vector3([2.4, 1.2, 0.0, -1.2][i], y - 0.4, side * 2.0)
				var knee := Vector3(lerpf(root.x, foot.x, 0.48), maxf(y + 3.4, foot.y + 3.2) - (0.4 if absf(i - 1.5) < 1.0 else 0.0), lerpf(root.z, foot.z, 0.6))
				var dim := 0.7 if side < 0.0 else 1.0
				bone(root, knee, 1.15, SideRigs.mul(hx("#3a354a"), dim), 3)
				bone(knee, foot, 0.9, SideRigs.mul(hx("#2c283a"), dim), 4)
		if hang:
			bone(Vector3(-2.6, y + 3.0, 0), Vector3(-2.6, y + 22.0, 0), 0.2, hx("#b8b8c4"), 8)
		vox("spider", Vector3(0, y, 0), rz(rear * 0.35 - lunge * 0.15))

	# -------------------------------------------------------------- lupo snodato: galoppo vero
	func _wolf(dt: float, moved: float) -> void:
		var t := clock
		var air: bool = str(st.get("state", "")) == "leap"
		var run := speed > 0.5 and not air
		var p := _gait(dt, moved, 7.4, 0.36) if run else 0.0
		var low := 0.0 if air else crouch
		var u := air_u
		var gather := sin(TAU * p) if run else 0.0
		var body_y := 8.4 + (0.9 * sin(TAU * p - 0.9) if run else sin(t * 2.2) * 0.12) - low * 2.1
		var cx := -2.0
		var chest := Vector3(cx + 3.4 - gather * 0.35, body_y + (0.5 * sin(TAU * p + 0.6) if run else 0.0), 0)
		var hips := Vector3(cx - 4.0 + gather * 0.55, body_y - 0.2 + (-0.55 * sin(TAU * p + 0.6) if run else 0.0) + low * 0.2, 0)
		var mid := (chest + hips) * 0.5 + Vector3(0, gather * 0.5 + 0.2, 0)
		var roll := 0.13 * sin(TAU * p + 0.6) if run else (lerpf(0.45, -0.4, u) if air else 0.0)
		# anteriore?, lato, sfasamento: i posteriori quasi insieme, poi gli anteriori
		for leg_row in [[false, -1.0, 0.10], [true, -1.0, 0.58], [false, 1.0, 0.0], [true, 1.0, 0.48]]:
			var fore: bool = leg_row[0]
			var side: float = leg_row[1]
			var root: Vector3 = (chest + Vector3(0.9, -1.6, side * 2.0)) if fore else (hips + Vector3(-0.4, -0.8, side * 2.0))
			var home: float = chest.x + 1.6 if fore else hips.x - 0.6
			var fx := home
			var fy := 0.0
			var lifted := 0.0
			if run:
				var f := SideRigs.foot_path(p + float(leg_row[2]), 7.4, 2.9, 0.36)
				fx = home + float(f["x"])
				fy = f["y"]
				lifted = f["air"]
			if air:
				fx = root.x + lerpf(4.6, 3.0, u) if fore else root.x - lerpf(4.8, 1.2, u)
				fy = maxf(0.0, root.y - (lerpf(3.2, 6.4, u) if fore else lerpf(3.6, 4.4, u)))
			var paw := Vector3(fx, fy + 0.6, side * 2.0)
			# il segmento basso: dritto in appoggio, ripiegato mentre la zampa torna avanti
			var fold := (0.5 if fore else 0.2) if air else lifted * (1.5 if fore else 0.9)
			var ang := PI * 0.5 + fold if fore else PI * 0.5 + 0.55 + fold * 0.5
			var joint := paw + Vector3(cos(ang) * 2.6, sin(ang) * 2.6, 0)
			var leg := SideRigs.ik(root, joint, 3.6, 3.5, -1.0 if fore else 1.0)
			var shift: Vector3 = (leg[1] as Vector3) - joint
			var dim := 0.66 if side < 0.0 else 1.0
			bone(root, leg[0], 1.8 if fore else 2.2, SideRigs.mul(hx("#45434e"), dim), 2)
			bone(leg[0], leg[1], 1.4, SideRigs.mul(hx("#3c3a46"), dim), 2)
			var sole := paw + Vector3(shift.x, shift.y, 0)
			bone(leg[1], sole, 1.15, SideRigs.mul(hx("#34323c"), dim), 2)
			box(sole + Vector3(0.6, -0.15, 0), rz(-fold * 0.6), Vector3(2, 1, 1.7), SideRigs.mul(hx("#24222a"), dim))
		box(mid, rz(roll * 0.6 + gather * 0.08), Vector3(5.4, 4.2, 4.2), hx("#474551"))
		vox("whips", hips, rz(roll * 1.2))
		vox("wchest", chest, rz(roll * 0.5))
		var bite := (0.65 if u < 0.62 else 0.05) if air else 0.12 + (0.08 * maxf(0.0, sin(TAU * p)) if run else 0.0)
		var head := chest + Vector3(5.4, 1.2 - low * 0.8 + (-0.45 * sin(TAU * p + 0.6) if run else 0.0), 0)
		bone(chest + Vector3(2, 0.8, 0), head, 2.8, hx("#4c4a56"), 2)
		var hm := rz(roll * 0.3 - 0.06)
		vox("whead", head, hm)
		vox("wjaw", head + hm * Vector3(1, -2, 0), hm * rz(-bite))
		# la coda segue con ritardo, pezzo dopo pezzo
		var q := hips + Vector3(-3.2, 1, 0)
		var a := PI - 0.15
		for i in 5:
			a += 0.2 * sin(TAU * p - i * 0.9) if run else 0.07 * sin(t * 2.0 - i * 0.6) + 0.14
			var next := q + Vector3(cos(a) * 1.7, sin(a) * 1.7, 0)
			bone(q, next, 2.1 - i * 0.22, hx("#3a3844"), 1)
			q = next

	# -------------------------------------------------------------- lupo d'ombra: muso, criniera, artigli; il resto e' fumo
	func _shadow_wolf() -> void:
		var t := clock
		var air: bool = str(st.get("state", "")) == "leap"
		var run := speed > 0.5 and not air
		var low := 0.0 if air else crouch
		var u := air_u
		var y := 7.0 + sin(t * (11.0 if run else 2.4)) * (0.7 if run else 0.35) - low * 2.4
		var fx := -1.0 - low * 1.5
		var pitch := 0.1 * cos(t * 11.0) if run else -0.12 * low
		var gape := 0.14
		if air:
			pitch = lerpf(0.4, -0.35, u)
			gape = 0.75 if u < 0.75 else 0.05
		var turn := rz(pitch)
		var trail := 15.0 if run else (20.0 if air else 3.0)
		# il fumo: cubi che nascono dalle spalle, restano indietro e si rimpiccioliscono fino a sparire
		for i in 46:
			var life := fposmod(t * (1.9 if run or air else 0.8) + i * 0.137, 1.0)
			var s := (1.0 - life) * 3.1 * (0.65 + fposmod(i * 0.61, 1.0) * 0.7) + 0.2
			var at := Vector3(fx - 2.5 - life * (trail * 0.75 + 3.0) + sin(i * 7.3) * 1.3,
					maxf(0.5, y - 0.6 + sin(i * 3.1) * 2.3 * (1.0 - life * 0.4) + life * (1.2 if run or air else 4.0) + sin(t * 5.0 + i) * 0.4),
					sin(i * 5.7) * 2.4 * (1.0 - life * 0.5))
			box(at, rz(i + t * 2.0 * (1.0 if i % 2 else -1.0)), Vector3.ONE * s * (1.0 if life < 0.75 else (1.0 - life) * 4.0), SideRigs.mul(hx("#5a4682"), 0.9 + life * 0.6))
		vox("smane", Vector3(fx, y, 0), turn)
		var head := Vector3(fx, y, 0) + turn * Vector3(6, 0.2 - low * 0.4, 0)
		vox("shead", head, rz(pitch * 0.5 - 0.04))
		vox("sjaw", head + rz(pitch * 0.5) * Vector3(0.8, -2, 0), rz(pitch * 0.5 - gape))
		var out := 1.0 if air else (0.45 if run else 0.2)
		for z: float in [-2.6, 2.6]:
			var paw := Vector3(fx + 2.4 + out * 4.4 + (sin(t * 11.0 + z) * 1.4 if run else 0.0), y - 3.6 + out * 1.3 + (cos(t * 11.0 + z) * 0.8 if run else 0.0), z)
			bone(Vector3(fx + 1.2, y - 1.6, z), paw, 1.5, SideRigs.mul(hx("#241e30"), 0.7 if z < 0.0 else 1.0), 2)
			for k in range(-1, 2):
				flat_box(paw + Vector3(1, -0.3 + k * 0.5, 0), Vector3(1.4, 0.4, 0.5), hx("#cfc7b0"))

	# -------------------------------------------------------------- chi vola: l'ala batte VERSO chi guarda
	## il bordo davanti e quello dietro di una striscia d'ala, e il colore dei suoi cubi
	func _wing_shape(s: float, i: int) -> Vector2:
		var saw: float = [0.0, 1.0, 0.45][i % 3]
		var lead := 0.0
		var trail := 0.0
		match kind:
			"bat":
				lead = 2.6 - s * s * 3.4 + sin(s * 3.1) * 1.2
				trail = -5.0 + s * 3.2 + saw * 2.1 * (1.0 - s * 0.4)
			"gargoyle":
				lead = 3.0 - s * s * 3.8 + sin(s * 3.1) * 1.6
				trail = -5.4 + s * 3.0 + saw * 2.4 * (1.0 - s * 0.4)
			"crow":
				lead = 2.8 - pow(s, 3) * 3.2
				trail = -3.8 + s * 0.8 - (0.5 * (i % 2) if s < 0.62 else 0.0)
				if s > 0.7:
					trail = -3.0 + (3.2 if i % 2 else 0.0) - (s - 0.7) * 3.0
			_:
				lead = 3.4 - pow(s, 3) * 3.8
				trail = -4.8 + s * 1.2 - (i % 2) * 0.9
				if s > 0.72:
					trail = -3.4 + (3.6 if i % 2 else 0.0)
		return Vector2(lead, minf(trail, lead - 0.9))

	func _wing_colour(at: float, i: int, edge: bool) -> Color:
		match kind:
			"bat":
				return hx("#6a444e") if edge else (hx("#573840") if i % 3 == 0 else hx("#34121c"))
			"gargoyle":
				return hx("#74707c") if edge else (hx("#605b68") if i % 3 == 0 else hx("#2c2634"))
			"crow":
				return hx("#38405a") if edge else (hx("#14161e") if at < -1.6 else hx("#232a3c"))
		return hx("#6a5266") if edge else (hx("#1e1422") if at < -2.0 else (hx("#3a283c") if at < 0.0 else hx("#503a50")))

	func _wing(root: Vector3, side: float, cfg: Dictionary, glide: bool, folded: float, limp: float) -> void:
		var cols: int = cfg["cols"]
		var ds: float = float(cfg["span"]) / cols
		var beat := fposmod(clock * float(cfg["rate"]), 1.0)
		var y := root.y
		var z := root.z
		for i in cols:
			var s := (i + 0.5) / cols
			var ang := 0.0
			var fold := 0.0
			if glide:
				ang = float(cfg["glide"]) + 0.05 * sin(clock * 3.0 - s * 2.0) + s * s * 0.22
			else:
				# la discesa dell'ala (che spinge) dura piu' della risalita, e la punta arriva dopo la spalla
				var q := fposmod(beat - s * float(cfg["lag"]), 1.0)
				var wave := PI * (q / 0.58) if q < 0.58 else PI + PI * ((q - 0.58) / 0.42)
				ang = float(cfg["mid"]) + cos(wave) * float(cfg["amp"]) * (0.62 + 0.55 * s)
				var q2 := fposmod(beat - s * float(cfg["lag"]) * 0.6, 1.0)
				var wave2 := PI * (q2 / 0.58) if q2 < 0.58 else PI + PI * ((q2 - 0.58) / 0.42)
				fold = maxf(0.0, -sin(wave2)) * maxf(0.0, s - 0.38) / 0.62
			ang = lerpf(ang, 0.75, dive)
			fold = lerpf(fold, maxf(0.0, s - 0.2) * 1.25, dive)
			ang = lerpf(ang, 1.3, folded)
			fold = lerpf(fold, clampf(s * 1.4, 0.0, 1.0), folded)
			ang = lerpf(ang, -0.45 - s * 0.3, limp)
			var dy := sin(ang) * ds * (1.0 - fold * 0.4)
			var dz := cos(ang) * ds * (1.0 - fold * 0.4) * side
			var cy := y + dy * 0.5
			var cz := z + dz * 0.5
			y += dy
			z += dz
			var shape := _wing_shape(s, i)
			var back := fold * float(cfg["sweep"]) + maxf(dive, folded) * s * 5.0
			var turn := Basis(Vector3.RIGHT, -side * ang)
			var dim := (0.66 if side < 0.0 else 1.0) * (1.0 + 0.12 * sin(ang))
			var tall := Vector2(dy, dz).length() + 0.35
			var at := shape.y
			while at < shape.x:
				var w := minf(1.25, shape.x - at)
				var edge := at + 1.25 >= shape.x
				box(Vector3(root.x + at + w * 0.5 - back, cy, cz), turn, Vector3(w + 0.06, 1.15 if edge else 0.55, tall), SideRigs.mul(_wing_colour(at, i, edge), dim))
				at += 1.25

	func _flyer() -> void:
		var cfg: Dictionary = SideRigs.WINGS[kind]
		var t := clock
		var state: String = st.get("state", "idle")
		var folded := 1.0 if state == "perch" else 0.0
		var limp := 1.0 if state == "stunned" else 0.0
		# il corvo ogni tanto smette di battere e plana
		var glide := kind == "crow" and state == "idle" and fposmod(t, 3.0) > 2.2
		var turn_beat := TAU * fposmod(t * float(cfg["rate"]), 1.0)
		var bob := sin(t * 1.6) * 0.5 if glide else -cos(turn_beat) * float(cfg["bob"]) * (1.0 - dive) * (1.0 - folded) * (1.0 - limp)
		var pitch := lerpf(0.07 * sin(turn_beat), -0.55, dive)
		if state in ["windup", "rise_up"]:
			pitch += 0.2
		var high := float(SideRigs.FLY_HIGH[kind]) / (SideRigs.V * float(SideRigs.SIZE[kind]))
		var pos := Vector3(0, high + bob, 0)
		var turn := rz(pitch)
		var root := pos + turn * Vector3(0.6 if kind == "harpy" else 0.4, 1.4, 0)
		var at := func(v: Vector3) -> Vector3: return pos + turn * v
		_wing(root + Vector3(0, 0, -1.8), -1.0, cfg, glide, folded, limp)
		# coda e zampe seguono il corpo con ritardo
		var lag := sin(turn_beat - 1.4) * (0.15 if glide else 1.0) * (1.0 - dive)
		match kind:
			"crow":
				for i in range(-2, 3):
					bone(at.call(Vector3(-4, 0, i * 0.5)), at.call(Vector3(-9.5, -0.6 + lag * 0.7 + i * 0.15, i * 1.35)), 1.15, SideRigs.mul(hx("#151720"), 1.0 + 0.1 * (i % 2)), 3)
			"bat":
				bone(at.call(Vector3(-4, -0.5, 0)), at.call(Vector3(-7.5, -2.0 + lag * 0.8, 0)), 1.2, hx("#241c2a"), 3)
			"gargoyle":
				var q: Vector3 = at.call(Vector3(-5, -1, 0))
				var a := 3.4
				for i in 5:
					a += 0.1 + 0.14 * sin(turn_beat - i * 0.9) - dive * 0.14
					var next := q + Vector3(cos(a) * 1.9, sin(a) * 1.9, 0)
					bone(q, next, 1.8 - i * 0.2, hx("#42414a"), 1)
					q = next
				box(q, rz(a), Vector3(2.2, 2.4, 1), hx("#55545c"))
			"harpy":
				for i in 3:
					bone(at.call(Vector3(-4, -0.5 - i * 0.5, i - 1)), at.call(Vector3(-9 + i, -1.4 - i * 1.4 + lag * 0.8, (i - 1) * 1.8)), 1.3, SideRigs.mul(hx("#2c2230"), 0.9 + i * 0.12), 3)
		if kind != "crow":
			for z: float in [-1.7, 1.7]:
				var hip: Vector3 = at.call(Vector3(-1.4, -2.2, z))
				# in picchiata gli artigli vanno avanti; in volo penzolano
				var foot := hip + Vector3(lerpf(-1.8 + lag * 0.6, 4.6, dive), lerpf(-3.8 - absf(lag) * 0.3, -3.2, dive), 0)
				var leg := SideRigs.ik(hip, foot, 2.6, 2.8, 1.0)
				var col := hx("#6c5e34") if kind == "harpy" else (hx("#4a4950") if kind == "gargoyle" else hx("#241c2a"))
				var wide := 0.9 if kind == "bat" else 1.4
				bone(hip, leg[0], wide + 0.3, SideRigs.mul(col, 0.7 if z < 0.0 else 1.0), 2)
				bone(leg[0], leg[1], wide, SideRigs.mul(col, 0.7 if z < 0.0 else 1.0), 2)
				for k in 2:
					box((leg[1] as Vector3) + Vector3(0.8, -0.2 - k * 0.7, 0), rz(-0.4 - k * 0.5), Vector3(1.7, 0.45, 0.6), hx("#b0a890"))
		elif dive > 0.4:
			for z: float in [-1.0, 1.0]:
				bone(at.call(Vector3(0, -2.4, z)), at.call(Vector3(3.4, -5, z)), 0.9, hx("#4a4234"), 2)
		vox(kind, pos, turn)
		_wing(root + Vector3(0, 0, 1.8), 1.0, cfg, glide, folded, limp)

	# ================================================================== TUTTI GLI ALTRI PERSONAGGI
	# ------------------------------------------------------------------ chi cammina su due gambe: stesse gambe dello scheletro
	func _folk(dt: float, moved: float) -> void:
		var f: Dictionary = SideRigs.FOLK[kind]
		var d := {"stride": 6.4, "lift": 1.5, "duty": 0.6, "bob": 0.34, "hip": 8.2, "torso": 5.4, "lean": 0.1, "thigh": 4.4, "shin": 4.4,
				"leg_w": 1.7, "arm_w": 1.4, "shoulder": 3.2, "upper": 3.4, "fore": 3.4, "weapon": "", "blade": 7.0, "shield": false,
				"head": "fh:" + kind, "body": "folk"}
		d.merge(f.get("gait", {}), true)
		d["leg"] = hx(f["leg"])
		d["shin_col"] = hx(f.get("shin_col", f["leg"]))
		d["boot"] = hx(f.get("boot", "#221c1a"))
		d["arm"] = hx(f["arm"])
		d["hand"] = hx(f.get("hand", f["arm"]))
		for k in ["weapon", "blade", "shield", "claws", "reach", "long_robe", "sleeves"]:
			if f.has(k):
				d[k] = f[k]
		_humanoid(d, dt, moved)

	## cio' che si porta addosso: mantello, gonna, spallacci, coda, ali
	func _folk_torso(hip: Vector3, spine: Basis, walking: bool, p: float) -> void:
		var f: Dictionary = SideRigs.FOLK[kind]
		if f.has("cape"):
			for s in 5:
				var sway := sin(TAU * p * 2.0 - s * 0.7) * 0.15 * s if walking else sin(clock * 1.8 - s * 0.6) * 0.1 * s
				box(hip + spine * Vector3(-3.1, 5.6, 0) + Vector3(-s * (0.95 if walking else 0.5) + sway, -s * 1.9, 0),
						rz(-(0.5 if walking else 0.2)), Vector3(1, 2.4, 5.0 + s * 0.3), SideRigs.mul(hx(f["cape"]), 1.0 - s * 0.07))
		if f.has("skirt"):
			_cloth(hip, float(f.get("skirt_long", 4.4)), 2.2, hx(f["skirt"]), walking, p, f.get("ragged", false))
		if f.has("robe"):
			_long_robe(hip, hx(f["robe"]), walking, p)
		vox("ft:" + kind, hip, spine)
		if f.has("belt"):
			box(hip + spine * Vector3(0, 0.7, 0), spine, Vector3(5.2, 0.9, 5.8), hx(f["belt"]))
		if f.has("apron"):
			box(hip + spine * Vector3(2.9, 0.4, 0), spine * rz(0.06), Vector3(0.7, 6.0, 4.0), hx(f["apron"]))
		if f.has("shoulders"):
			var wide: float = float((f.get("gait", {}) as Dictionary).get("shoulder", 3.2))
			var top: float = float((f.get("gait", {}) as Dictionary).get("torso", 5.4))
			for z: float in [-wide, wide]:
				box(hip + spine * Vector3(0, top + 0.1, z), spine, Vector3(3.8, 2.6, 2.6), hx(f["shoulders"]))
		if f.has("quiver"):
			box(hip + spine * Vector3(-3.0, 4.2, 1.4), spine * rz(0.35), Vector3(1.8, 5.2, 1.8), hx(f["quiver"]))
		if f.has("tail"):
			var q := hip + Vector3(-1.8, 0.2, 0)
			var a := PI + 0.55
			for i in 6:
				a += (0.16 * sin(TAU * p - i * 0.9) if walking else 0.09 * sin(clock * 2.2 - i * 0.7)) - 0.05
				var next := q + Vector3(cos(a) * 1.6, sin(a) * 1.6, 0)
				if next.y < 0.7:
					next.y = 0.7
				bone(q, next, 1.9 - i * 0.25, hx(f["tail"]), 1)
				q = next
		if f.has("wings"):
			var cfg: Dictionary = SideRigs.WINGS["bat"]
			var real := kind
			var root := hip + spine * Vector3(-1.8, 4.6, 0)
			kind = "bat"
			_wing(root + Vector3(0, 0, -1.6), -1.0, cfg, false, 0.0, 0.0)
			_wing(root + Vector3(0, 0, 1.6), 1.0, cfg, false, 0.0, 0.0)
			kind = real

	## le armi che gli altri non hanno
	func _heavy_weapon(weapon: String, grip: Vector3, d: Dictionary, rec: bool) -> void:
		var ang := 1.15
		if strike > 0.0:
			ang = lerpf(1.15 if rec else 2.5, -0.7, strike)
		elif wind > 0.0:
			ang = lerpf(1.15, 2.5, wind)
		var way := Vector3(cos(ang), sin(ang), 0)
		var side := Vector3(way.y, -way.x, 0)
		var long: float = d["blade"]
		match weapon:
			"club":
				bone(grip - way * 1.5, grip + way * long, 0.9, hx("#5a4630"), 5)
				box(grip + way * (long + 0.6), rz(ang), Vector3(4.6, 3.0, 3.0), hx("#6a5a46"))
			"axe", "hammer":
				bone(grip - way * 2.5, grip + way * long, 0.8, hx("#5a4630"), 6)
				if weapon == "axe":
					box(grip + way * (long - 1.0) + side * 1.7, rz(ang), Vector3(3.2, 3.0, 0.8), hx("#a8a8b2"))
					box(grip + way * (long - 1.0) - side * 0.8, rz(ang), Vector3(1.6, 1.2, 0.8), hx("#78787e"))
				else:
					box(grip + way * long, rz(ang), Vector3(2.2, 3.8, 2.4), hx("#7a7a84"))
			"spear":
				var aim_way := Vector3(0.35, 1.0, 0).normalized().lerp(Vector3(1.0, 0.05, 0), maxf(wind, strike)).normalized()
				var push := aim_way * (strike * 3.0 - wind * 2.0)
				bone(grip + push - aim_way * 7.0, grip + push + aim_way * 8.0, 0.7, hx("#6a4a2a"), 10)
				box(grip + push + aim_way * 9.2, rz(Vector2(aim_way.x, aim_way.y).angle()), Vector3(2.8, 1.1, 0.7), hx("#b8bcc4"))
			"cleaver":
				bone(grip, grip + way * long, 1.0, hx("#9a9aa4"), 4)
				box(grip + way * (long * 0.7) + side * 0.8, rz(ang), Vector3(long * 0.55, 2.2, 0.6), hx("#c0c0c8"))

	# ------------------------------------------------------------------ bestie a quattro zampe: topo, cervo, coniglio, volpe
	func _quad(dt: float, moved: float) -> void:
		var q: Dictionary = SideRigs.QUADS[kind]
		var hop: bool = q.get("hop", false)
		var run := speed > 0.35
		var stride: float = q["stride"]
		var p := _gait(dt, moved, stride, 0.4 if hop else 0.5) if run else 0.0
		var long: float = q["long"]
		var tall: float = q["leg"]
		var jump := maxf(0.0, sin(TAU * p)) * float(q.get("jump", 0.0)) if run and hop else 0.0
		var y := tall + 1.4 + jump + (sin(TAU * 2.0 * p) * 0.35 if run and not hop else sin(clock * 2.4) * 0.1)
		var lunge := strike * 2.2 - wind * 1.4
		var pitch := (0.25 * cos(TAU * p) if run and hop else 0.0) - wind * 0.12
		var body := Vector3(lunge, y, 0)
		var turn := rz(pitch)
		var leg_col := hx(q["leg_col"])
		var half := tall * 0.58 + 0.4
		for i in 4:
			var fore := i % 2 == 1
			var side := -1.0 if i < 2 else 1.0
			var offset := (0.5 if fore else 0.0) if hop else (0.0 if (fore == (side > 0.0)) else 0.5)
			var root := body + turn * Vector3(long * (0.62 if fore else -0.62), -0.9, side * float(q["wide"]))
			var home := root.x + (0.3 if fore else -0.3)
			var foot := {"x": 0.0, "y": 0.0, "air": 0.0}
			if run:
				foot = SideRigs.foot_path(p + offset, stride, tall * 0.5, 0.4 if hop else 0.5)
			var paw := Vector3(home + float(foot["x"]), float(foot["y"]) + jump * 0.7 + 0.4, root.z)
			var leg := SideRigs.ik(root, paw, half, half, -1.0 if fore else 1.0)
			var dim := 0.68 if side < 0.0 else 1.0
			var thick: float = q["leg_w"]
			bone(root, leg[0], thick * 1.25, SideRigs.mul(leg_col, dim), 2)
			bone(leg[0], leg[1], thick, SideRigs.mul(leg_col, dim * 0.9), 2)
			box((leg[1] as Vector3) + Vector3(0.4, -0.15, 0), Basis.IDENTITY, Vector3(thick * 1.6, 0.7, thick * 1.3), SideRigs.mul(hx(q["paw"]), dim))
		vox("qb:" + kind, body, turn)
		var neck: Vector2 = q["neck"]
		var nod := sin(TAU * 2.0 * p + 0.6) * 0.3 if run else sin(clock * 1.6) * 0.12
		var head := body + turn * Vector3(long + neck.x + strike * 0.8, neck.y + nod - wind * 0.5, 0)
		if neck.y > 2.5:
			bone(body + turn * Vector3(long * 0.7, 0.8, 0), head + Vector3(-0.6, -0.6, 0), 2.2, hx(q["coat"]), 3)
		vox("qh:" + kind, head, rz(-0.05 - strike * 0.2 + wind * 0.15))
		var at := body + turn * Vector3(-long - 0.6, 0.6, 0)
		var a: float = q["tail_from"]
		var segs: int = q["tail_n"]
		for i in segs:
			a += 0.18 * sin(TAU * p - i * 0.9) if run else 0.08 * sin(clock * 2.0 - i * 0.6)
			var next := at + Vector3(cos(a) * float(q["tail_len"]), sin(a) * float(q["tail_len"]), 0)
			next.y = maxf(next.y, 0.6)
			var w: float = q["tail_w"]
			bone(at, next, w * (1.0 - 0.1 * i), hx(q["tail_end"] if i == segs - 1 and q.has("tail_end") else q["tail"]), 1)
			at = next

	# ------------------------------------------------------------------ la melma: si schiaccia e scivola
	func _ooze(dt: float, moved: float) -> void:
		var run := speed > 0.25
		var p := _gait(dt, moved, 3.0, 0.5) if run else fposmod(clock * 0.5, 1.0)
		var wave := sin(TAU * p)
		var squash := 1.0 + wave * (0.2 if run else 0.07) - wind * 0.25 + strike * 0.35
		var wide := 1.0 / sqrt(maxf(squash, 0.5))
		var reach := (cos(TAU * p) * 0.9 if run else 0.0) + strike * 2.4 - wind * 1.0
		vox("ooze_base", Vector3(reach * 0.35, 0, 0), Basis.from_scale(Vector3(wide * (1.0 + absf(wave) * 0.08), squash, wide)))
		vox("ooze_top", Vector3(reach, 3.4 * squash, 0), Basis.from_scale(Vector3(wide, squash, wide)))
		for i in 5:      # le gocce che restano indietro
			var life := fposmod(clock * 0.8 + i * 0.2, 1.0)
			var s := (1.0 - life) * 1.8 + 0.3
			flat_box(Vector3(-5.0 - life * (5.0 if run else 1.5), s * 0.5, sin(i * 2.3) * 3.0), Vector3(s * 1.4, s, s * 1.4), SideRigs.mul(hx("#6a4048"), 0.8 + 0.3 * life))

	# ------------------------------------------------------------------ il rospo: salta, atterra, gonfia la gola
	func _toad(dt: float, moved: float) -> void:
		var run := speed > 0.35 or str(st.get("state", "")) == "leap"
		var p := _gait(dt, moved, 6.0, 0.4) if speed > 0.35 else 0.0
		var up := 0.0
		if run:
			up = maxf(0.0, sin(PI * clampf((p - 0.4) / 0.6, 0.0, 1.0)))
		if str(st.get("state", "")) == "leap":
			up = sin(PI * air_u)
		var y := up * 5.0
		var pitch := up * 0.35 - wind * 0.15
		var body := Vector3(strike * 1.5, 4.0 + y - wind * 0.8, 0)
		var skin := hx("#6a7a50")
		for side: float in [-1.0, 1.0]:
			var dim := 0.68 if side < 0.0 else 1.0
			var hip := body + Vector3(-2.4, -0.6, side * 3.4)
			var foot := Vector3(-1.0 - up * 5.5, maxf(0.5, y * 0.35 + 0.5), side * 4.4)
			var leg := SideRigs.ik(hip, foot, 3.6, 3.8, 1.0)
			bone(hip, leg[0], 2.4, SideRigs.mul(skin, dim * 0.82), 2)
			bone(leg[0], leg[1], 1.5, SideRigs.mul(skin, dim * 0.74), 2)
			box((leg[1] as Vector3) + Vector3(0.8, -0.2, 0), rz(-up * 0.7), Vector3(3.2, 0.7, 2.0), SideRigs.mul(skin, dim * 0.66))
			var hand := Vector3(body.x + 3.4 + up * 1.4, maxf(0.5, y * 0.8), side * 3.0)
			bone(body + Vector3(2.2, -1.0, side * 2.6), hand, 1.4, SideRigs.mul(skin, dim * 0.8), 2)
			flat_box(hand + Vector3(0.6, 0, 0), Vector3(2.0, 0.6, 1.8), SideRigs.mul(skin, dim * 0.66))
		vox("toad", body, rz(pitch))
		var puff := 1.0 + maxf(0.0, sin(clock * 3.0)) * 0.35 + wind * 0.5
		box(body + rz(pitch) * Vector3(4.2, -1.6, 0), rz(pitch), Vector3(2.0 * puff, 1.6 * puff, 3.4), hx("#a8a878"))

	# ------------------------------------------------------------------ il fuoco fatuo: galleggia, con la scia
	func _wisp() -> void:
		var bob := sin(clock * 2.6) * 1.1
		var at := Vector3(strike * 3.0 - wind * 1.5, 9.5 + bob, 0)
		var swell := 1.0 + sin(clock * 7.0) * 0.07 + wind * 0.3
		vox("wisp", at, Basis.from_scale(Vector3.ONE * swell))
		var drag := 6.0 if speed > 0.35 else 1.5
		for i in 18:
			var life := fposmod(clock * 1.2 + i * 0.0556 * 3.0, 1.0)
			var s := (1.0 - life) * 2.4 + 0.3
			var pos := at + Vector3(-life * (drag + 2.0) + sin(i * 4.1 + clock * 3.0) * 0.8, -life * 5.5 + sin(i * 2.7) * 1.2, sin(i * 5.3 + clock * 2.0) * 2.0 * (1.0 - life * 0.5))
			box(pos, rz(i + clock * 2.0), Vector3.ONE * s, Color(0.45, 0.62, 0.78, 0.8 + 0.18 * life))
		for i in 4:      # scintille che gli girano attorno
			var a := clock * 2.2 + i * TAU / 4.0
			flat_box(at + Vector3(cos(a) * 5.0, sin(a * 1.7) * 1.8, sin(a) * 5.0), Vector3.ONE * 0.8, Color(0.75, 0.95, 1.0, 0.35))
