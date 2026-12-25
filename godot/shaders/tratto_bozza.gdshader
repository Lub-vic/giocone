shader_type spatial;
// MOCKUP: i tratti della bozza (nastri fatti da scripts/tratto_bozza.gd). UV = lungo il tratto e di traverso, UV2.x = distanza, COLOR = colore e calco
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform sampler2D t_forma : filter_nearest, repeat_disable;
uniform sampler2D t_luce : filter_nearest, repeat_disable;
uniform sampler2D t_parte : filter_nearest, repeat_disable;
uniform float nel_mondo = 0.0;
uniform float ppm = 1600.0;
uniform float dietro = 0.16;       // quanto si vedono le linee di costruzione che passano dietro
varying float z;
float h1(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
void vertex() { z = UV2.x; }
void fragment() {
	vec4 f = texelFetch(t_forma, ivec2(FRAGCOORD.xy), 0);
	float vis = f.a > 0.5 && f.b < z - 0.13 ? dietro : 1.0;
	float lato = 1.0 - abs(UV.y);
	// lontano dalla figura il tratto si perde (niente fili tesi fra una mano e la veste)
	float u = clamp(ppm / max(z, 0.1) / 260.0, 0.3, 5.0);
	float vicino_f = f.a;
	for (int i = 0; i < 16; i++) {
		float an = float(i) * 0.7854;
		vicino_f = max(vicino_f, texelFetch(t_forma, ivec2(FRAGCOORD.xy + vec2(cos(an), sin(an)) * u * (i < 8 ? 6.0 : 13.0)), 0).a * (i < 8 ? 1.0 : 0.6));
	}
	vis *= vicino_f;
	// matita grassa: la grana della carta mangia il segno dove la mano e' leggera
	float carta = h1(floor(FRAGCOORD.xy / 1.4)) * 0.6 + vn(FRAGCOORD.xy * 0.23) * 0.4;
	float secco = vn(vec2(UV.x * 0.16, UV.y * 1.6 + UV2.y));
	float a = smoothstep(0.0, 0.45, lato) * smoothstep(0.05, 0.4, COLOR.a + secco * 0.35 - carta * 0.55);
	ALPHA = clamp(a * vis * (0.55 + 0.45 * COLOR.a), 0.0, 1.0);
	ALBEDO = COLOR.rgb;
	if (nel_mondo > 0.5) {
		vec3 somma = vec3(0.0); vec3 tinta = vec3(0.0);
		for (int i = 0; i < 9; i++) {
			float an = float(i) * 0.7854;
			ivec2 q = ivec2(FRAGCOORD.xy + (i == 8 ? vec2(0.0) : vec2(cos(an), sin(an)) * u * 9.0));
			vec4 lc = texelFetch(t_luce, q, 0);
			if (lc.a > 0.5) { somma += lc.rgb; vec4 pc = texelFetch(t_parte, q, 0); tinta += vec3(mod(pc.r, 2.0), pc.gb); }
		}
		float luce = dot(somma, vec3(0.33)) / max(dot(tinta, vec3(0.33)), 0.02);
		ALBEDO *= clamp(luce * 0.8, 0.12, 1.0);
	}
}
