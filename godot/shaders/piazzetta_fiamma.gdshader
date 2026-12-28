shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float fase = 0.0;
varying float a;
void vertex() {
	a = UV.y;
	float t = TIME * 7.0 + fase * 6.28;
	VERTEX.x += (sin(t + a * 5.0) * 0.16 + sin(t * 1.7 + a * 9.0) * 0.07) * a;
	VERTEX.z += (cos(t * 0.9 + a * 4.0) * 0.16) * a;
	VERTEX.y *= 0.82 + 0.25 * sin(t * 0.8) + 0.1 * sin(t * 2.3);
}
void fragment() {
	float l = floor(clamp(a, 0.0, 1.0) * 5.0) / 5.0;
	ALBEDO = mix(vec3(2.4, 1.15, 0.22), vec3(1.5, 0.20, 0.015), smoothstep(0.1, 0.8, l));
}
