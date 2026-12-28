shader_type spatial;
// Le pozzanghere: guardano davvero in su. Dal punto di vista si calcola il raggio riflesso: ci passano le nuvole, la luna
// (che scivola di pozza in pozza mentre si cammina) e il fuoco, se il raggio lo incontra. Sul bordo svaniscono nella pietra bagnata.
render_mode specular_schlick_ggx, depth_draw_never, shadows_disabled;
uniform vec3 fuoco = vec3(0.0, 1.1, 0.0);
uniform float grana = 1.0;                     // con la risoluzione bassa i pixel dipinti sono piu' grossi
uniform float fuoco_k = 1.0;
uniform vec3 luna = vec3(0.12, 0.97, -0.2);
uniform vec3 passo = vec3(0.0, -99.0, 0.0);      // dove cammina Kilgore: increspa
uniform float passo_k = 0.0;
varying vec3 w;
float h1(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
float onde(vec2 p) {
	float a = vn(p * 2.0 + TIME * 0.25) * 0.012;
	float q = length(p - passo.xz);
	a += sin(q * 22.0 - TIME * 13.0) * exp(-q * 2.4) * 0.03 * passo_k;
	return a;
}
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = (floor(w.xz * 16.0 * grana) + 0.5) / (16.0 * grana);
	float o = onde(p);
	vec3 n = normalize(vec3((o - onde(p + vec2(0.05, 0.0))) / 0.05, 1.0, (o - onde(p + vec2(0.0, 0.05))) / 0.05));
	vec3 ray = normalize(vec3(p.x, w.y, p.y) - CAMERA_POSITION_WORLD);
	vec3 r = reflect(ray, n); r.y = abs(r.y);
	vec2 s = r.xz / max(r.y, 0.2) + p * 0.06;
	float nub = vn(s * 3.0 + vec2(TIME * 0.05, 0.0)) * 0.6 + vn(s * 7.0 + vec2(TIME * 0.08, 3.0)) * 0.4;
	vec3 cielo = mix(vec3(0.003, 0.005, 0.012), vec3(0.008, 0.012, 0.022), smoothstep(0.42, 0.72, nub));
	float m = acos(clamp(dot(r, normalize(luna)), -1.0, 1.0));
	cielo += vec3(0.75, 0.85, 1.0) * (smoothstep(0.052, 0.045, m) * mix(1.5, 0.5, smoothstep(0.45, 0.7, nub)) + exp(-m * 9.0) * 0.16);
	vec3 a = fuoco - vec3(p.x, w.y, p.y);
	float k = max(dot(a, r), 0.0);
	float d = length(a - r * k);
	cielo += vec3(1.0, 0.36, 0.07) * (smoothstep(0.55, 0.2, d) * 2.2 + exp(-d * 1.6) * 0.5) * fuoco_k;
	ALBEDO = vec3(0.012, 0.012, 0.013);
	EMISSION = cielo * 0.8;
	ROUGHNESS = 0.3;
	SPECULAR = 0.12;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALPHA = 0.9 * smoothstep(0.0, 0.7, COLOR.a);
}
