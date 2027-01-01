shader_type spatial;
// IL FUMO DEL DEPOSITO (forge_colpo.gd): una coltre scura che sta sopra il terzo piano e dall'alto nasconde il labirinto
// dei tubi; attorno a Kilgore c'e' un cerchio libero. In prima persona (occhi a 1,75) la coltre resta sopra la testa.
// Si piega come il resto del mondo (w3d_curve) e svanisce quando il carburante e' rubato (velo -> 0).
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, world_vertex_coords;

global uniform vec3 w3d_player;
global uniform vec3 w3d_curve;                    // x = curvatura, y = inizio bolla, z = fine bolla
uniform float velo = 1.0;                         // 0..1: quanto e' fitto
uniform float raggio = 2.1;                       // celle: il cerchio libero attorno all'eroe
uniform vec3 tinta = vec3(0.017, 0.012, 0.012);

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
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		s += vn(p) * a;
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return s;
}

void vertex() {
	wpos = VERTEX;
	vec2 d = VERTEX.xz - w3d_player.xz;
	float dist = length(d);
	float f = smoothstep(w3d_curve.y, w3d_curve.z, dist);
	VERTEX.y -= w3d_curve.x * dist * dist + f * 18.0;
}

void fragment() {
	float t = TIME;
	vec2 p = wpos.xz;
	vec2 w = vec2(fbm(p * 0.22 + vec2(t * 0.03, 0.0)), fbm(p * 0.22 + vec2(5.2, 1.3) - vec2(0.0, t * 0.025)));
	float n = fbm(p * 0.35 + w * 1.6 + vec2(t * 0.02, t * 0.012));
	float denso = smoothstep(0.22, 0.7, n);                         // ciuffi piu' fitti e squarci piu' radi
	float d = length(p - w3d_player.xz);
	float libero = smoothstep(raggio * 0.6, raggio * 1.7, d);       // il cerchio libero attorno all'eroe
	ALBEDO = tinta * (0.45 + 1.3 * n);
	ALPHA = clamp((0.92 + 0.08 * denso) * libero * velo, 0.0, 0.985);
}
