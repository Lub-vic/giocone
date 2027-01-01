shader_type spatial;
// Il rintocco della campana dell'Esattore (esattore.gd): il pavimento si increspa come acqua. Il fronte e' una cresta che piega
// quello che c'e' sotto, dietro vengono gli echi sempre piu' deboli e la polvere alzata. Niente cerchi disegnati.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D schermo : hint_screen_texture, filter_linear, repeat_disable;
uniform float raggio = 1.0;      // dove sta il fronte, in celle
uniform float lato = 10.0;       // mezzo lato del piano, in celle
uniform float forza = 1.0;       // cala mentre si allontana
uniform float seme = 0.0;
varying vec3 wp;

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 345.45));
	p += dot(p, p + 34.345);
	return fract(p.x * p.y);
}

float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

// l'altezza dell'onda: x = quanto si e' dietro al fronte
float onda(float x) {
	return x < 0.0 ? exp(-x * x * 9.0) : cos(x * 5.6) * exp(-x * 0.55);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 q = (UV - 0.5) * 2.0 * lato;
	float d = length(q);
	vec2 dir = q / max(d, 0.001);
	// il fronte non e' un compasso: le pietre lo frenano qua e la'
	float sb = (vn(dir * 3.0 + seme) - 0.5) * 0.34 + (vn(wp.xz * 1.7 + seme) - 0.5) * 0.22;
	float x = raggio + sb - d;
	float a = onda(x);
	float pendenza = (onda(x + 0.05) - onda(x - 0.05)) * 10.0;
	float vivo = forza * smoothstep(0.0, 0.5, d) * smoothstep(lato, lato - 1.2, d);
	vec2 su = (VIEW_MATRIX * vec4(dir.x, 0.0, dir.y, 0.0)).xy * vec2(1.0, -1.0);
	vec3 c = texture(schermo, SCREEN_UV + su * pendenza * 0.0085 * vivo).rgb;
	// il rilievo: il fianco verso la campana prende luce, quello fuori va in ombra
	c *= 1.0 + clamp(pendenza * 0.24, -0.8, 1.5) * vivo;
	// la cresta: bronzo caldo, spezzata
	float rotto = smoothstep(0.25, 0.75, vn(wp.xz * 5.0 + seme * 3.0));
	float cresta = exp(-x * x * 60.0) * mix(0.35, 1.0, rotto);
	// dove il pavimento e' nero il rilievo si vede lo stesso: un filo di luce fredda sul fianco illuminato
	c += vec3(0.17, 0.13, 0.11) * max(pendenza, 0.0) * 0.17 * vivo * (0.5 + 0.5 * rotto);
	c += vec3(0.95, 0.42, 0.14) * cresta * rotto * 0.13 * vivo;
	// la polvere alzata, appena dietro
	float polv = exp(-max(x, 0.0) * 1.1) * smoothstep(-0.05, 0.25, x) * vn(wp.xz * 2.4 - dir * raggio * 1.3);
	c = mix(c, vec3(0.34, 0.27, 0.22), polv * 0.58 * vivo);
	ALBEDO = c;
	ALPHA = clamp((exp(-max(x, 0.0) * 0.4) * smoothstep(-0.75, -0.15, x)) * 1.6, 0.0, 1.0) * clamp(vivo * 1.4, 0.0, 1.0);
}
