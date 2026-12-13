shader_type spatial;
// Getto d'acqua del Gargoyle: quasi trasparente, rifrange appena, scorre in modo irregolare.
render_mode cull_disabled, unshaded;

uniform vec3 colore : source_color = vec3(0.6, 0.75, 0.8);
uniform float velocita = 1.1;
varying vec3 lpos;

float h(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float n(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	vec2 q = vec2(lpos.x * 2.3 + lpos.z * 1.7, lpos.y * 1.3 + TIME * velocita);
	float r = n(q) * 0.6 + n(q * 2.7 + 7.3) * 0.4;
	float rim = pow(1.0 - clamp(abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0), 2.0);
	ALBEDO = colore * (0.8 + 0.3 * r);
	ALPHA = clamp(0.03 + 0.10 * r + 0.25 * rim, 0.0, 0.4);
}
