shader_type spatial;
// IL BUIO DELLE STANZE CHIUSE di Castel Malora (castello.gd): un coperchio nero sopra le stanze dove Kilgore non c'e'.
// Si piega come il resto del mondo (w3d_curve). forza 1 = mai vista, 0 = la stanza dove si e'.
render_mode unshaded, cull_disabled, world_vertex_coords, shadows_disabled;

global uniform vec3 w3d_player;
global uniform vec3 w3d_curve;
uniform float forza = 1.0;

void vertex() {
	vec2 d = VERTEX.xz - w3d_player.xz;
	float dist = length(d);
	VERTEX.y -= w3d_curve.x * dist * dist + smoothstep(w3d_curve.y, w3d_curve.z, dist) * 18.0;
}

void fragment() {
	ALBEDO = vec3(0.004, 0.004, 0.007);
	ALPHA = forza;
}
