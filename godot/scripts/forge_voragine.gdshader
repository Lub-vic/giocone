shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// la parete lontana della voragine: roccia quasi nera, un chiarore di brace che sale dal basso e muore nel buio
varying vec3 p;
float h2(vec2 v) { return fract(sin(dot(v, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 v) {
	vec2 i = floor(v); vec2 f = fract(v); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { p = VERTEX; }
void fragment() {
	vec2 q = vec2(UV.x * 46.0, p.y);
	float grande = n2(q * vec2(0.16, 0.10)) * 0.65 + n2(q * vec2(0.42, 0.21) + 7.0) * 0.35;
	float solchi = n2(q * vec2(1.1, 0.26) + 3.0) * 0.6 + n2(q * vec2(2.7, 0.8)) * 0.4;
	float quota = max(p.y + (grande - 0.5) * 9.0, 0.0);
	float brace = exp(-quota * 0.135) * smoothstep(40.0, 16.0, p.y);
	brace *= 0.55 + 0.45 * n2(vec2(q.x * 0.09, TIME * 0.12));
	vec3 col = mix(vec3(0.010, 0.007, 0.008), vec3(0.235, 0.064, 0.024), brace);
	col *= mix(0.55, 1.15, solchi);
	ALBEDO = col;
}
