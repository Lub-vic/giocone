shader_type spatial;
// La zona dove il tempo cambia (tempo.gd): nessun contorno, e' l'immagine che si altera. Togliere anni la sbiadisce e la raffredda,
// metterli la ingiallisce e la macchia; a ogni scatto l'aria ondeggia una volta dal centro verso fuori.
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D schermo : hint_screen_texture, filter_linear, repeat_disable;
uniform float forza = 0.0;      // quanto si vede
uniform float verso = -1.0;     // -1 toglie, +1 mette
uniform float onda = 1.0;       // 0..1: dove e' arrivata l'onda dell'ultimo scatto
uniform float ora = 0.0;

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return n(p) * 0.55 + n(p * 2.1 + 7.3) * 0.3 + n(p * 4.3 + 1.7) * 0.15; }

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float lento = fbm(p * 2.2 + vec2(ora * 0.18, -ora * 0.13));
	float m = smoothstep(0.98, 0.45, r + (lento - 0.5) * 0.55) * forza;
	// l'aria: tremolio leggero, e l'onda dello scatto
	vec2 dir = p / max(r, 0.001);
	float fronte = exp(-pow((r - onda * 1.05) * 7.0, 2.0)) * (1.0 - onda) * step(r, 1.0);
	vec2 storto = (vec2(fbm(p * 3.0 + ora * 0.7), fbm(p * 3.0 - ora * 0.6 + 4.0)) - 0.5) * 0.010 * m;
	storto += dir * fronte * 0.022 * verso * forza;
	vec3 c = textureLod(schermo, SCREEN_UV + storto, 0.0).rgb;
	float g = dot(c, vec3(0.3, 0.55, 0.15));
	// il bordo vero della zona sta a 0.8: frastagliato, come carta che brucia (mettere) o brina (togliere)
	float orlo = r + (lento - 0.5) * 0.30 + (fbm(p * 7.0) - 0.5) * 0.16;
	float dentro = smoothstep(0.88, 0.70, orlo) * forza;
	float tratti = smoothstep(0.50, 0.68, fbm(p * 3.1 + vec2(ora * 0.25, 5.0)));      // la brace non fa mai un anello: solo qualche tratto
	float riga = smoothstep(0.62, 0.79, orlo) * smoothstep(0.90, 0.80, orlo) * forza;
	// crepe del terreno secco: dove due macchie si toccano
	float crepa = smoothstep(0.03, 0.0, abs(fbm(p * 4.0 + 11.0) - 0.5)) * dentro;
	float macchia = smoothstep(0.42, 0.72, fbm(p * 5.0 + 3.0));
	vec3 giovane = mix(vec3(g), c, 0.30) * vec3(0.86, 1.02, 1.16) * 1.35 + vec3(0.010, 0.018, 0.028);
	giovane += vec3(0.018, 0.028, 0.040) * riga * (0.3 + tratti);
	vec3 vecchio = mix(vec3(g), c, 0.15) * vec3(1.55, 1.05, 0.55) * mix(1.25, 0.75, macchia) + vec3(0.040, 0.022, 0.007) * mix(1.0, 0.45, macchia);
	vecchio *= 1.0 - 0.45 * crepa;
	vecchio = mix(vecchio, vecchio * 0.12, riga * 0.7);                                             // l'orlo annerito
	vecchio += vec3(0.11, 0.028, 0.004) * tratti * smoothstep(0.66, 0.72, orlo) * smoothstep(0.79, 0.73, orlo) * forza;  // la brace subito dentro
	vec3 col = mix(giovane, vecchio, step(0.0, verso));
	m = max(dentro, riga);
	ALBEDO = mix(c, col, clamp(m * 1.1, 0.0, 1.0));
	ALPHA = clamp(m * 2.0 + fronte * forza * 2.0, 0.0, 1.0) * smoothstep(1.0, 0.92, r);
}
