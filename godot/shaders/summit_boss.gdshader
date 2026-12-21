shader_type spatial;
// Il Campanaro: facce piatte e tinte per faccia. Il tetto della torre e' "solido": cio' che di lui scende sotto il
// pavimento viene tenuto dietro il bordo lontano (come stoffa che ci si appoggia), invece di attraversarlo.
render_mode cull_disabled, fog_disabled;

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
	NORMAL = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	vec3 alb = ALBEDO;
	float rough = roughness_k;
	float met = metallic_k;
	if (usura > 0.0) {
		vec3 q = lp * 0.5;
		// sporco: chiazze larghe e morbide piu' scure, con un filo di grana
		float largo = vn3(q * 0.9 + 2.0) * 0.65 + vn3(q * 2.1) * 0.35;
		float grana = vn3(q * 9.0);
		alb *= mix(1.0, 0.7 + 0.45 * largo, usura) * mix(1.0, 0.92 + 0.16 * grana, usura);
		// ruggine: poche zone grandi dai bordi sfumati e frastagliati (il disturbo fine sposta il bordo), che colano verso il basso
		vec3 w = vec3(q.x * 1.1, q.y * 0.45, q.z * 1.1);
		float zona = vn3(w + 11.0) * 0.6 + vn3(w * 2.3 + 4.0) * 0.28 + vn3(q * 6.0) * 0.12;
		float ruggine = smoothstep(0.63, 0.80, zona) * usura;
		float macchia = 0.55 + 0.45 * vn3(q * 5.0 + 9.0);      // dentro la zona non e' uniforme: piu' scura e piu' chiara
		vec3 rust = mix(vec3(0.14, 0.055, 0.025), vec3(0.30, 0.125, 0.045), macchia);
		alb = mix(alb, rust, ruggine * 0.75);
		rough = mix(rough, 0.95, ruggine);
		met = mix(met, 0.0, ruggine);
	}
	ALBEDO = alb;
	ROUGHNESS = rough;
	METALLIC = met;
}
