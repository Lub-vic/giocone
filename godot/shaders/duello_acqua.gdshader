shader_type spatial;
// L'acqua nera della palude del duello (duello_vista.gd): riflette cio' che sta sopra la linea dei piedi,
// tremolando; col gelo si fa pallida e crepata.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float line_y = 0.7;     // altezza sullo schermo della linea dei lottatori
uniform float tm = 0.0;
uniform float ice = 0.0;

float crack(vec2 p) {
	vec2 c = floor(p);
	vec2 f = fract(p);
	float a = 9.0;
	float b = 9.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 o = vec2(float(i), float(j));
			vec2 s = fract(sin((c + o) * mat2(vec2(127.1, 311.7), vec2(269.5, 183.3))) * 43758.5453);
			float d = length(o + s - f);
			if (d < a) { b = a; a = d; } else { b = min(b, d); }
		}
	}
	return 1.0 - smoothstep(0.0, 0.05, b - a);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float below = uv.y - line_y;
	float wob = (sin(uv.y * 260.0 + tm * 4.0) + sin(uv.y * 97.0 - tm * 2.3 + uv.x * 30.0)) * 0.0016 * (1.0 - ice);
	vec3 deep = vec3(0.012, 0.028, 0.036);
	vec3 col = deep;
	if (below > 0.0) {
		vec3 mirror = texture(screen_tex, vec2(uv.x + wob, line_y - below * 1.05)).rgb;
		col = mix(deep, mirror, mix(0.5, 0.65, ice) * clamp(1.0 - below * 3.5, 0.0, 1.0));
	}
	// poche strisce di luce, lunghe e rade
	float lane = floor(UV.y * 3.0);
	float seed = fract(sin(lane * 91.7) * 437.5);
	float run = fract(UV.x * (0.11 + seed * 0.09) + seed * 7.0 + tm * (0.05 + seed * 0.05));
	float glint = smoothstep(0.12, 0.0, abs(run - 0.5)) * smoothstep(0.12, 0.0, abs(fract(UV.y * 3.0) - 0.5));
	col += vec3(0.07, 0.11, 0.15) * glint * (1.0 - ice);
	col = mix(col, col * 0.6 + vec3(0.17, 0.28, 0.34) + vec3(0.35, 0.45, 0.5) * crack(UV * 0.9), ice * 0.8);
	ALBEDO = col;
	// ai bordi si perde nel fango
	ALPHA = 0.94 * smoothstep(0.0, 0.22, UV2.x) * smoothstep(0.0, 0.22, UV2.y);
}
