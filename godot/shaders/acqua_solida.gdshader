shader_type spatial;
// Le masse d'acqua (la bordata dalla bocca, l'onda sul selciato): si vede attraverso, storto, e gli spigoli prendono
// la luce fredda. COLOR.r = schiuma, COLOR.a = opacita'.
render_mode unshaded, blend_mix, depth_draw_always, cull_back, shadows_disabled;

uniform sampler2D schermo : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec3 tinta : source_color = vec3(0.50, 0.62, 0.68);
uniform vec3 luce : source_color = vec3(0.55, 0.64, 0.70);

float h(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float n(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float vene = n(vec2(UV.x * 1.9, UV.y * 0.6 - TIME * 5.0));
	vec3 nn = normalize(NORMAL);
	vec3 dietro = texture(schermo, clamp(SCREEN_UV + nn.xy * vec2(-0.03, 0.03), vec2(0.001), vec2(0.999))).rgb;
	float filo = pow(clamp(1.0 - abs(dot(nn, normalize(VIEW))), 0.0, 1.0), 2.0);
	vec3 su = (INV_VIEW_MATRIX * vec4(nn, 0.0)).xyz;
	float luna = smoothstep(0.35, 1.0, dot(su, normalize(vec3(-0.35, 0.85, 0.25))));
	vec3 col = dietro * tinta + vec3(0.045, 0.075, 0.095);
	col = mix(col, luce, clamp(0.6 * filo + 0.22 * luna + 0.45 * smoothstep(0.6, 0.85, vene), 0.0, 0.8));
	col = mix(col, luce * 1.05, smoothstep(0.35, 0.75, COLOR.r + (vene - 0.5) * 0.7) * 0.85);
	ALBEDO = col;
	ALPHA = COLOR.a;
}
