shader_type spatial;
// MIASMI DELLA PALUDE (la conca della Cosa, cosa_boss.gd): veli bassi e sottili di vapore rosa scuro (il cielo infetto), che si sfilacciano e
// scorrono piano. Si sommano a quello che c'e' sotto: non coprono, colorano appena. Uno per piano, bordi sfumati.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 colore : source_color = vec3(0.55, 0.14, 0.34);
uniform float forza = 0.10;                 // quanto si vede: poco
uniform float seme = 0.0;                   // ogni velo ha la sua forma
uniform float velocita = 0.025;

float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float s = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { s += vn(p) * a; p *= 2.03; a *= 0.5; } return s; }

void fragment() {
	float t = TIME * velocita;
	vec2 p = UV * vec2(3.0, 2.0) + vec2(seme * 7.3, seme * 3.1);
	float n = fbm(p + vec2(t, t * 0.6)) * fbm(p * 1.7 - vec2(t * 0.7, -t * 0.4) + 3.1);
	float fili = smoothstep(0.16, 0.42, n);                 // a fili e chiazze, mai una nebbia piena
	float bordo = 1.0 - smoothstep(0.22, 0.5, length((UV - 0.5) * vec2(1.0, 1.3)));
	ALBEDO = colore;
	ALPHA = fili * bordo * forza;
}
