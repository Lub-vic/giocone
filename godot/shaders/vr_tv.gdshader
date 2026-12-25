shader_type spatial;
// Il televisore della stanza VR: niente antenna, solo neve.
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
#include "res://shaders/vr_buio.gdshaderinc"
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	float t = floor(TIME * 14.0);
	float neve = h(floor(UV * vec2(64.0, 50.0)) + mod(t, 61.0));
	float banda = smoothstep(0.0, 0.2, fract(UV.y * 0.7 - TIME * 0.12)) * 0.3;
	vec2 d = abs(UV - 0.5) * 2.0;
	float bordo = 1.0 - smoothstep(0.65, 1.1, max(d.x, d.y) + 0.3 * d.x * d.y);
	ALBEDO = vec3(0.20, 0.30, 0.38) * (0.25 + neve * 0.75 + banda) * (0.8 + 0.2 * sin(UV.y * 160.0)) * bordo * (1.0 - vr_buio);
}
