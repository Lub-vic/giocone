shader_type spatial;
// Il Debito delle Forge (forge_debito_gobbo.gd): facce piatte con una tinta per faccia (colore per vertice), come il Campanaro
// da cui nasce. Si piega col mondo (stessa curvatura e stessa bolla di w3d.gdshader) e puo' brillare di luce propria (brace, neon).
render_mode world_vertex_coords, cull_disabled;

global uniform vec3 w3d_player;
global uniform vec3 w3d_curve;                    // x = curvatura, y = inizio bolla, z = fine bolla
uniform float roughness_k = 0.9;
uniform float metallic_k = 0.0;
uniform float emit_k = 0.0;                       // quanto brilla (0 = spenta)
uniform vec3 tinta = vec3(1.0);                   // per le superfici senza colore per vertice (cavi, occhi)

void vertex() {
	vec2 d = VERTEX.xz - w3d_player.xz;
	float dist = length(d);
	float f = smoothstep(w3d_curve.y, w3d_curve.z, dist);
	VERTEX.y -= w3d_curve.x * dist * dist + f * 18.0;
}

void fragment() {
	NORMAL = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	vec3 c = pow(COLOR.rgb * tinta, vec3(2.2));
	ALBEDO = c;
	ROUGHNESS = roughness_k;
	METALLIC = metallic_k;
	EMISSION = c * emit_k;
}
