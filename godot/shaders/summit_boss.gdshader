shader_type spatial;
// Il Campanaro: facce piatte e tinte per faccia. Il tetto della torre e' "solido": cio' che di lui scende sotto il
// pavimento viene tenuto dietro il bordo lontano (come stoffa che ci si appoggia), invece di attraversarlo.
render_mode cull_disabled, fog_disabled;

uniform float roughness_k = 0.9;
uniform float metallic_k = 0.0;
uniform vec3 roof_origin;          // dove sta la vetta nel mondo
uniform float unit = 0.12;         // quanto vale un cubo delle figure
uniform float solid = 1.0;         // 0 = si puo' passare (la maschera che si posa sul tetto)

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 q = (w - roof_origin) / unit;
	if (solid > 0.0 && q.z > -91.0 && abs(q.x) < 126.0) {
		// sopra il pavimento di 16 cubi e' libero; scendendo viene spinto indietro oltre l'orlo
		float low = (1.0 - smoothstep(1.0, 16.0, q.y)) * solid;
		float depth = min(1.0, (q.z + 91.0) / 80.0);
		q.z = mix(q.z, -91.0 - (1.0 - depth) * 6.0, low);
		w = q * unit + roof_origin;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	}
}

void fragment() {
	NORMAL = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = roughness_k;
	METALLIC = metallic_k;
}
