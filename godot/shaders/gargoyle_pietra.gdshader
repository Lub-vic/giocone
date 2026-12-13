shader_type spatial;
// Il Gargoyle scolpito (tools/gargoyle_scultura.py): pietra a facce piatte come Gigowatt, colore e ombre delle pieghe
// gia' nei vertici; qui si aggiunge la grana, la luce vera e un filo freddo sui bordi perche' la sagoma si legga di notte.
render_mode cull_disabled;

uniform float rugosita = 0.9;
uniform float grana = 0.16;
uniform vec3 filo : source_color = vec3(0.30, 0.42, 0.62);
uniform float forza_filo = 0.9;
uniform float luce_propria = 0.0;
varying vec3 lpos;

void vertex() {
	lpos = VERTEX;
}

float h31(vec3 p) { p = fract(p * vec3(.1031, .1030, .0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }

void fragment() {
	vec3 n = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	NORMAL = n;
	float g = h31(floor(lpos * 90.0));
	float su = clamp((INV_VIEW_MATRIX * vec4(n, 0.0)).y, 0.0, 1.0);
	// le facce rivolte al cielo prendono tutta la luna e la pioggia: senza questo la testa si brucia
	ALBEDO = COLOR.rgb * (1.0 - grana + grana * 2.0 * g) * mix(1.0, 0.5, su);
	ROUGHNESS = rugosita;
	float rim = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 2.5);
	EMISSION = filo * rim * forza_filo * 0.35 + COLOR.rgb * luce_propria;
}

// un tetto alla luce che la pietra riceve (tutte le luci insieme): niente macchie bianche
void light() {
	vec3 add = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
	DIFFUSE_LIGHT = min(DIFFUSE_LIGHT + add, vec3(0.95));
}
