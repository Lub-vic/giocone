shader_type spatial;
// Il buio dello stormo (stormo.gd): un velo a tutto schermo, bucato e tinto dalle luci; raggi attorno alla bolla,
// onde d'urto e il bianco dello scoppio. Coordinate: UV dello schermo, raggi in parti dell'altezza.
render_mode unshaded, blend_premul_alpha, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled;

uniform vec4 spot[24];      // centro, raggio, quanto apre il buio
uniform vec4 tint[24];      // colore, quanto ne aggiunge
uniform int count = 0;
uniform vec4 ring[4];       // centro, raggio, vita
uniform vec4 ring_col[4];
uniform int rings = 0;
uniform vec4 globe;         // centro, raggio, forza dei raggi
uniform float aspect = 1.777;
uniform float dark = 0.0;
uniform float white = 0.0;
uniform float tm = 0.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 p = uv * vec2(aspect, 1.0);
	float open = 0.0;
	vec3 glow = vec3(0.0);
	for (int i = 0; i < count; i++) {
		float d = distance(p, spot[i].xy * vec2(aspect, 1.0)) / max(spot[i].z, 0.001);
		float k = clamp(1.0 - d, 0.0, 1.0);
		open = max(open, smoothstep(0.0, 0.75, k) * spot[i].w);
		glow += tint[i].rgb * tint[i].a * k * k;
	}
	if (globe.z > 0.0) {
		vec2 v = p - globe.xy * vec2(aspect, 1.0);
		float d = length(v) / globe.z;
		float a = atan(v.y, v.x) + tm * 0.35;
		float beam = pow(0.5 + 0.5 * sin(a * 9.0 + sin(a * 4.0 + tm)), 7.0);
		glow += vec3(0.5, 0.38, 1.0) * beam * globe.w * smoothstep(0.9, 1.15, d) * clamp(1.0 - (d - 1.0) / 2.6, 0.0, 1.0);
	}
	for (int i = 0; i < rings; i++) {
		float d = abs(distance(p, ring[i].xy * vec2(aspect, 1.0)) - ring[i].z);
		glow += ring_col[i].rgb * ring[i].w * clamp(1.0 - d / (0.006 + 0.02 * ring[i].w), 0.0, 1.0);
	}
	ALBEDO = mix(glow, vec3(0.9, 0.9, 0.97), white);
	ALPHA = mix(dark * (1.0 - open), 1.0, white);
}
