shader_type spatial;
// Versione a cell shading (prova). Il Campanaro: facce piatte e tinte per faccia. Il tetto della torre e' "solido": cio' che di lui scende sotto il
// pavimento viene tenuto dietro il bordo lontano (come stoffa che ci si appoggia), invece di attraversarlo.
render_mode cull_disabled, fog_disabled;
#include "res://shaders/cel_colossi.gdshaderinc"

uniform float roughness_k = 0.9;
uniform float metallic_k = 0.0;
uniform vec3 roof_origin;          // dove sta la vetta nel mondo
uniform float unit = 0.12;         // quanto vale un cubo delle figure
uniform float solid = 1.0;         // 0 = si puo' passare (la maschera che si posa sul tetto)
uniform float usura = 0.0;          // metallo vecchio: ruggine a macchie e colature, graffi e sporco (0 = pulito)
varying vec3 lp;

float h3(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float vn3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	lp = VERTEX;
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
	vec3 nf = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	vec3 n = normalize(NORMAL);
	if (dot(n, nf) < 0.0) n = -n;
	n = cel_normale(n, nf);
	NORMAL = n;
	vec3 c = cel_tinta(pow(COLOR.rgb, vec3(2.2)) * mix(1.0, 1.35, clamp(metallic_k, 0.0, 1.0)), 0.035);
	if (usura > 0.0) {      // la ruggine: poche macchie piatte dal bordo netto
		vec3 q = lp * 0.5;
		float zona = vn3(vec3(q.x * 1.1, q.y * 0.45, q.z * 1.1) + 11.0) * 0.8 + vn3(q * 3.0) * 0.2;
		c = mix(c, vec3(0.17, 0.075, 0.035), step(0.74, zona) * usura * 0.8);
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	AO = 0.45;      // la luce diffusa non deve riempire le ombre
	METALLIC = 0.0;
	float bordo = step(0.70, 1.0 - clamp(dot(n, VIEW), 0.0, 1.0));      // un filo freddo e netto sulla sagoma, come le figure
	EMISSION = c * vec3(0.55, 0.65, 1.0) * 0.03 + vec3(0.06, 0.10, 0.125) * bordo;
}

void light() {
	DIFFUSE_LIGHT += cel_banda(dot(NORMAL, LIGHT)) * ATTENUATION * LIGHT_COLOR / PI;
	// il lampo del metallo: una macchia netta, del colore della luce
	SPECULAR_LIGHT += step(0.955, dot(NORMAL, normalize(LIGHT + VIEW))) * ATTENUATION * LIGHT_COLOR / PI * 0.30 * metallic_k;
}
