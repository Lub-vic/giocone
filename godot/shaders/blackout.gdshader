shader_type canvas_item;
// Il blackout (Atto III): salta la luce del mondo. Si vede solo attorno a Kilgore; dei nemici restano i mirini e i colpi in volo.

uniform sampler2D schermo : hint_screen_texture, filter_linear;
uniform vec2 centro = vec2(0.5);       // Kilgore, in frazioni di schermo
uniform float raggio = 0.28;           // in altezze di schermo
uniform float buio = 0.0;              // 0..1
uniform vec2 nemici[24];
uniform int quanti = 0;
uniform vec2 colpi[24];
uniform int volanti = 0;

void fragment() {
	vec2 forma = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec2 p = SCREEN_UV * forma;
	vec3 c = texture(schermo, SCREEN_UV).rgb;
	float l = length(p - centro * forma);
	vec3 spento = c * 0.035 * vec3(0.7, 0.8, 1.2);
	vec3 lume = mix(c, min(c * 2.1 + 0.012, vec3(1.0)), buio);      // quel poco che si vede si deve leggere: e' gia' notte
	vec3 col = mix(lume, spento, buio * smoothstep(raggio * 0.55, raggio, l));
	vec3 rosso = vec3(1.0, 0.10, 0.06);
	float segno = 0.0;
	for (int i = 0; i < quanti; i++) {
		vec2 a = nemici[i] * forma;
		vec2 ab = centro * forma - a;
		float h = clamp(dot(p - a, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0);
		float filo = smoothstep(0.0022, 0.0006, length(p - a - ab * h)) * (1.0 - h) * 0.8;      // il mirino: parte da lui e si perde
		float punto = smoothstep(0.0085, 0.004, length(p - a));
		segno = max(segno, max(filo, punto));
	}
	col = mix(col, rosso, segno * buio);
	for (int i = 0; i < volanti; i++) {
		col += vec3(1.0, 0.75, 0.35) * smoothstep(0.016, 0.0, length(p - colpi[i] * forma)) * buio;
	}
	COLOR = vec4(col, 1.0);
}
