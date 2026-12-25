class_name ClimbSet
extends RefCounted
## La scenografia della scalata: il campanile di pietra vecchia, le passerelle di legno consumato, le scale, e attorno
## bosco e cimitero. E' la scena di Godot SCENE (dal 4 dic): qui restano i materiali vivi, le luci e gli aiuti comuni.
## Tutto in unita' delle figure (ClimbRules), poi scalato in celle.

const V := 0.0625 * 0.95 * 2.0       # lato di un cubo, come SideRigs.V
const GROUND := -26.0                # il piede della torre, sotto la prima rampa
const STONES := ["#4e4752", "#47404a", "#554a4c", "#434650", "#58505a", "#4a4440"]
const MOSS := ["#26351e", "#2e3b21", "#202d1b", "#383e22"]
const WOOD := ["#453021", "#4d3725", "#3b2a1d", "#503c27", "#412e20"]      # il legno delle croci e dei carri
const STONE := Color(0.205, 0.196, 0.215)      # la pietra della cappella, un po' piu' scura: con le torce sembrava pallida

var rules: ClimbRules
var sk                               # W3DSkin
var wall_mat: ShaderMaterial        # il materiale dei muri del mondo (giunti dei blocchi compresi)
var wood_mat: ShaderMaterial        # lo stesso, senza giunti: assi, scale, terra
var windows: Array = []             # finestre accese: punti nel riferimento della scalata, in celle
var flames: Array = []              # torce: davanti alla fiamma, stesso riferimento (le aggiunge climb_tower.gd)
const BRIGHT := 1.12                 # la torre si legge un poco meglio dei muri del villaggio, che hanno i lampioni


## raccoglie triangoli colorati e ne fa una mesh
class Mesher:
	var st := SurfaceTool.new()
	var used := false

	func _init() -> void:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

	func tri(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
		used = true
		for p: Vector3 in [a, b, c]:
			st.set_color(col)
			st.add_vertex(p)

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
		tri(a, b, c, col)
		tri(a, c, d, col)

	## un parallelepipedo orientato: centro, orientamento, misure (in unita' delle figure)
	func box(at: Vector3, basis: Basis, size: Vector3, col: Color) -> void:
		var h := size * 0.5
		var p: Array = []
		for k in 8:
			p.append((at + basis * Vector3(h.x if k & 1 else -h.x, h.y if k & 2 else -h.y, h.z if k & 4 else -h.z)) * ClimbSet.V)
		for f: Array in [[1, 3, 7, 5], [0, 4, 6, 2], [2, 6, 7, 3], [0, 1, 5, 4], [4, 5, 7, 6], [0, 2, 3, 1]]:
			quad(p[f[0]], p[f[1]], p[f[2]], p[f[3]], col)

	func mesh() -> ArrayMesh:
		return st.commit() if used else null


static func hash3(a: float, b: float, c := 0.0) -> float:
	var v := sin(a * 127.1 + b * 311.7 + c * 74.7) * 43758.5453
	return v - floorf(v)


static func tone(hex: String, k: float) -> Color:
	var c := Color.html(hex)
	return Color(clampf(c.r * k, 0.0, 1.0), clampf(c.g * k, 0.0, 1.0), clampf(c.b * k, 0.0, 1.0), 1.0)


## dove sta il punto (u, y) a distanza "o" dal muro: [posizione in unita', da che parte guarda il muro li']
static func on_tower(u: float, y: float, o: float) -> Array:
	var turn := floorf(u / ClimbRules.SIDE)
	var r := u - turn * ClimbRules.SIDE
	var base := turn * PI * 0.5
	var R := ClimbRules.R
	var p: Vector3
	var ang := base
	if r < ClimbRules.FACE:
		p = Vector3(r - R, y, R + o)
	else:
		var th := (r - ClimbRules.FACE) / ClimbRules.CORNER * PI * 0.5
		p = Vector3(R + o * sin(th), y, R + o * cos(th))
		ang = base + th
	return [Basis(Vector3.UP, base) * p, ang]


static func make_material(gamma: float, strength: float, sat: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/campanile.gdshader")
	m.set_shader_parameter("gamma_in", gamma)
	m.set_shader_parameter("forza", strength)
	m.set_shader_parameter("saturazione", sat)
	return m


## luce di notte: poca di fronte, un filo dall'alto e una luce di taglio blu che disegna i contorni
static func night(m: ShaderMaterial, base_l: float, front: float, top: float, rim: float, from := Vector3(0.35, 0.28, -1.0)) -> ShaderMaterial:
	m.set_shader_parameter("luce_base", base_l)
	m.set_shader_parameter("luce_vista", front)
	m.set_shader_parameter("luce_alto", top)
	m.set_shader_parameter("taglio_dir", from)
	m.set_shader_parameter("taglio_forza", rim)
	return m


static func soft_texture() -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.0)])
	var tx := GradientTexture2D.new()
	tx.gradient = g
	tx.fill = GradientTexture2D.FILL_RADIAL
	tx.fill_from = Vector2(0.5, 0.5)
	tx.fill_to = Vector2(1.0, 0.5)
	return tx


## una macchia morbida sempre rivolta alla camera (bagliore o sbuffo di foschia); misure in celle
static func soft_quad(parent: Node3D, size: Vector2, col: Color, add := false) -> Array:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_color = col
	m.albedo_texture = soft_texture()
	m.disable_fog = true
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.disable_fog = true      # con la foschia si vedrebbe il riquadro
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return [mi, m]


## una copia del materiale del mondo, ferma: niente curvatura ne' quote del terreno (la torre sta a parte)
static func world_material(skin, joints: bool) -> ShaderMaterial:
	var m := (skin.mat as ShaderMaterial).duplicate() as ShaderMaterial
	for row: Array in [["curve", 0.0], ["fade_a", 150.0], ["fade_b", 170.0], ["ground_follow", 0.0], ["side_cut_exempt", 1.0],
			["patt", 1.0 if joints else 0.0], ["hero_glow", 0.66], ["near_cut", 0.0]]:
		m.set_shader_parameter(row[0], row[1])
	return m


## il gioco cambia luce e tinte del mondo a seconda dell'ora: la torre le segue
func follow_world() -> void:
	for m: ShaderMaterial in [wall_mat, wood_mat]:
		for key: String in ["boost", "sat_k", "floor_min", "gamma_in"]:
			var value: Variant = sk.mat.get_shader_parameter(key)
			if value != null:
				m.set_shader_parameter(key, float(value) * (BRIGHT if key == "boost" else 1.0))


## le luci delle finestre piu' vicine alla quota "y" (celle), con le stesse luci calde delle case
func set_lamps(base: Vector3, y: float) -> void:
	var near: Array = windows + flames
	near.sort_custom(func(a0, b0): return absf((a0 as Vector3).y - y) < absf((b0 as Vector3).y - y))
	var lamps := PackedVector4Array()
	var tints := PackedVector3Array()
	for i in 16:
		var w: Vector3 = base + near[i] if i < near.size() else Vector3.ZERO
		lamps.append(Vector4(w.x, w.y, w.z, 0.85 if i < near.size() else 0.0))
		tints.append(Vector3.ZERO)
	for m: ShaderMaterial in [wall_mat, wood_mat]:
		m.set_shader_parameter("lamps", lamps)
		m.set_shader_parameter("lamp_col", tints)


## la parte ferma (muri, passerelle, scale, dintorni) e' la scena di Godot SCENE, da modificare nell'editor. Le finestre
## accese sono i Marker3D del gruppo "FinestreAccese": la loro luce calda arriva sul muro vicino.
## Le passerelle e le scale della scena sono solo da vedere: dove si cammina lo decidono le regole (ClimbRules).
const SCENE := "res://scenes/torre/scenario.tscn"


func build(parent: Node3D, climb_rules: ClimbRules, skin = null) -> void:
	rules = climb_rules
	sk = skin
	wall_mat = ClimbSet.world_material(sk, true)
	wood_mat = ClimbSet.world_material(sk, false)
	follow_world()
	if not ResourceLoader.exists(SCENE):
		push_error("manca la scena della torre: " + SCENE)
		return
	var fixed: Node3D = (load(SCENE) as PackedScene).instantiate()
	parent.add_child(fixed)
	SceneBake.live_materials(fixed, {"wall": wall_mat, "wood": wood_mat})
	windows.clear()
	if fixed.has_node("FinestreAccese"):
		for mk: Node in fixed.get_node("FinestreAccese").get_children():
			if mk is Node3D:
				windows.append((mk as Node3D).position)
