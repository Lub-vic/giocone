shader_type canvas_item;
// La pellicola sporca dell'arrivo al campanile: grana che cambia a scatti, macchie ferme, bordi scuri, colore spento.

uniform sampler2D schermo : hint_screen_texture, filter_nearest;

float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1.0, 0.0)), f.x), mix(h1(i + vec2(0.0, 1.0)), h1(i + vec2(1.0, 1.0)), f.x), f.y); }

void fragment() {
	vec3 c = texture(schermo, SCREEN_UV).rgb;
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.82);
	vec2 px = floor(SCREEN_UV * vec2(640.0, 360.0));
	float fr = floor(TIME * 12.0);
	float grana = h1(px + fr * 17.3) - 0.5;
	c += grana * (0.012 + 0.022 * dot(c, vec3(0.33)));
	float macchia = vn(SCREEN_UV * vec2(9.0, 6.0)) * 0.6 + vn(SCREEN_UV * vec2(31.0, 22.0)) * 0.4;
	c *= 1.0 - smoothstep(0.55, 0.8, macchia) * 0.14;
	vec2 d = (SCREEN_UV - 0.5) * vec2(1.25, 1.1);
	c *= 1.0 - smoothstep(0.35, 0.85, length(d)) * 0.55;
	COLOR = vec4(c, 1.0);
}
