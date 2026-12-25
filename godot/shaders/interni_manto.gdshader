shader_type spatial;
// IL MANTO DEGLI INTERNI (interni_stile.gd): cio' che ricopre il pavimento di un luogo - acqua, melma, neve, foglie, cenere,
// muschio. Il bordo e' curvo e deciso per pixel (mai a celle). COLOR.r = quanto si e' vicini a un muro (0..1): con
// `ai_muri` positivo il manto si accumula lungo le pareti (neve, foglie, cenere), negativo nel mezzo (acqua).
// Si piega come il resto del mondo (w3d_curve) e prende le stesse luci.
render_mode world_vertex_coords, cull_disabled, specular_schlick_ggx, diffuse_lambert, blend_mix, depth_draw_never, shadows_disabled;

global uniform vec3 w3d_player;
global uniform vec3 w3d_curve;
uniform vec3 colore_a = vec3(0.1, 0.12, 0.13);
uniform vec3 colore_b = vec3(0.2, 0.24, 0.25);
uniform vec3 bordo = vec3(0.3, 0.33, 0.33);
uniform float soglia = 0.5;       // piu' alta = meno manto
uniform float scala = 0.22;       // macchie per cella
uniform float ai_muri = 0.0;
uniform float opaco = 0.9;
uniform float grana = 3.0;        // disegno interno: foglie e cenere fitte, acqua larga
uniform float moto = 0.0;         // liquidi: quanto scorre il disegno
uniform float vene = 0.0;         // liquidi e ghiaccio: riflessi sottili
uniform float luce = 0.0;         // luce propria (melma)
uniform float lucido = 0.0;

varying vec3 wpos;

float h1(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1.0, 0.0)), f.x), mix(h1(i + vec2(0.0, 1.0)), h1(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	return vn(p) * 0.55 + vn(p * 2.03 + vec2(1.7, 9.2)) * 0.3 + vn(p * 4.1 + vec2(5.1, 2.3)) * 0.15;
}

void vertex() {
	wpos = VERTEX;
	float dist = length(VERTEX.xz - w3d_player.xz);
	VERTEX.y -= w3d_curve.x * dist * dist + smoothstep(w3d_curve.y, w3d_curve.z, dist) * 18.0;
}

void fragment() {
	vec2 p = wpos.xz;
	float m = fbm(p * scala + 13.0) + (COLOR.r - 0.35) * ai_muri;
	float dentro = smoothstep(soglia, soglia + 0.035, m);
	if (dentro < 0.01) {
		discard;
	}
	vec2 onda = vec2(vn(p * 0.8 + TIME * 0.15), vn(p * 0.8 + 7.0 - TIME * 0.12)) * moto;
	float g = fbm(p * grana * 0.5 + onda);
	vec3 col = mix(colore_a, colore_b, smoothstep(0.25, 0.75, g));
	float riva = 1.0 - smoothstep(0.02, 0.09, m - soglia);
	col = mix(col, bordo, riva * 0.7);
	float v = pow(1.0 - abs(fbm(p * 1.1 + onda * 1.4 + 3.0) * 2.0 - 1.0), 14.0) * vene;
	float lum = 1.0 - smoothstep(w3d_curve.y * 0.45, w3d_curve.z, length(p - w3d_player.xz));
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = (col + colore_b * v) * (0.5 + 0.5 * lum);
	EMISSION = colore_b * (luce * (0.35 + 0.65 * g) + v * 0.12) * lum;
	ROUGHNESS = mix(1.0, 0.3, lucido);
	SPECULAR = 0.4 * lucido;
	ALPHA = dentro * opaco;
}
