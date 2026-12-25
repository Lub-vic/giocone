@tool
extends Node3D
## La fine del Casellante: il corpo ingrigisce e se ne va in cenere, dall'alto in basso. "quanto" si anima nella mossa
## "morte" di casellante.tscn: -1 spento, 0 corpo intero, 1 sparito. Il cappello, il bastone e le monete restano.
## Lo shader e' quello dei personaggi con due righe in piu', cosi' tutti gli altri non pagano niente.

const ALTO := 2.9

static var _sh: Shader

@export_range(-1.0, 1.0) var quanto := -1.0:
	set(v):
		quanto = v
		_applica()

var _mat: Array = []


static func _shader() -> Shader:
	if _sh == null:
		var c: String = (load("res://shaders/disegno.gdshader") as Shader).code
		c = c.replace("uniform vec4 col : source_color", "uniform float cenere = 0.0;\nuniform vec2 cenere_y = vec2(0.0, 3.0);\nuniform vec4 col : source_color")
		var dopo := "	vec3 glow = vec3(0.0);\n"
		c = c.replace(dopo, dopo + """	float cen_gr = 0.0;
	float cen_to = 1.0;
	{
		vec3 cq = floor(opos * 25.0) / 25.0;
		float gr = vn(cq.xy * 5.0 + cq.z * 3.0) * 0.6 + vn(cq.zy * 11.0 + 4.0) * 0.4;
		float su = clamp((wpos.y - cenere_y.x) / cenere_y.y, 0.0, 1.0);
		float resta = 1.3 - cenere * 1.65 + (gr - 0.5) * 0.45 - su;
		if (cenere > 0.12 && resta < 0.0) discard;
		cen_gr = smoothstep(0.0, 0.14, cenere);
		cen_to = 0.45 + gr * 0.9;
	}
""")
		var ultimo := "	EMISSION += glow;\n"
		c = c.replace(ultimo, ultimo + """	{
		float ca = max(dot(ALBEDO, vec3(0.34)), 0.2) * cen_to;
		float ce = dot(EMISSION, vec3(0.34)) * cen_to;
		ALBEDO = mix(ALBEDO, vec3(0.6, 0.61, 0.64) * ca, cen_gr);
		EMISSION = mix(EMISSION, vec3(0.6, 0.61, 0.64) * ce, cen_gr);
	}
""")
		_sh = Shader.new()
		_sh.code = c
	return _sh


func _applica() -> void:
	if not is_inside_tree():
		return
	var corpo := get_node_or_null("../Bacino") as Node3D
	if corpo == null:
		return
	corpo.visible = quanto < 0.999
	var volo := get_node_or_null("Volo") as CPUParticles3D
	if volo != null:
		volo.emitting = quanto > 0.1 and quanto < 0.93
		volo.position.y = clampf(ALTO * (1.3 - quanto * 1.65), 0.2, 2.2)
	if quanto < 0.0 and _mat.is_empty():
		return
	if _mat.is_empty():
		var visti := {}
		for mi: MeshInstance3D in corpo.find_children("*", "MeshInstance3D", true, false):
			var m := mi.material_override as ShaderMaterial
			if m != null and not visti.has(m):
				visti[m] = true
				_mat.append(m)
	for m: ShaderMaterial in _mat:
		m.shader = _shader() if quanto >= 0.0 else load("res://shaders/disegno.gdshader")
		m.set_shader_parameter("cenere", maxf(quanto, 0.0))
		m.set_shader_parameter("cenere_y", Vector2(global_position.y, ALTO * global_basis.get_scale().y))
	if quanto < 0.0:
		_mat.clear()


## la prima volta lo shader va compilato, e bloccava il gioco proprio allo stacco: lo si fa vedere un attimo, minuscolo,
## quando si carica la strada
static func scalda(figura: Node3D, dove: Vector3) -> void:
	var visti := {}
	for mi: MeshInstance3D in figura.get_node("Bacino").find_children("*", "MeshInstance3D", true, false):
		var m := mi.material_override as ShaderMaterial
		if m == null or visti.has(mi.mesh.surface_get_format(0)):
			continue
		visti[mi.mesh.surface_get_format(0)] = true
		var c := MeshInstance3D.new()
		c.mesh = mi.mesh
		c.layers = mi.layers
		var mc := m.duplicate() as ShaderMaterial
		mc.shader = _shader()
		c.material_override = mc
		figura.get_parent().add_child(c)
		c.global_position = dove
		c.scale = Vector3.ONE * 0.01
		c.get_tree().create_timer(1.5).timeout.connect(c.queue_free)
