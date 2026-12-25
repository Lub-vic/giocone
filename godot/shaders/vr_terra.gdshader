shader_type spatial;
// Il taglio della terra sul bordo del tavolo (VR): una parete che segue le quote del terreno, a strati, come una fetta di mondo.
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;

global uniform sampler2D w3d_elev : filter_linear;
global uniform vec4 w3d_elev_info;
uniform vec4 zona = vec4(0.0, 0.0, 1.0, 1.0);      // centro e mezze misure, nel mondo
uniform float fondo = -10.0;
uniform float luce = 1.0;
varying float sotto;
varying vec3 wp;

void vertex() {
	wp = vec3(zona.x + VERTEX.x * zona.z, 0.0, zona.y + VERTEX.z * zona.w);
	float e = 0.0;
	if (w3d_elev_info.z > 0.0) {
		e = textureLod(w3d_elev, clamp(wp.xz * w3d_elev_info.xy, vec2(0.0), vec2(1.0)), 0.0).r * w3d_elev_info.z;
	}
	e += 0.03;
	wp.y = VERTEX.y > 0.5 ? e : min(fondo, e - 0.5);
	sotto = e - wp.y;
	VERTEX = wp;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(wp, 1.0));
}

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }

void fragment() {
	float lungo = wp.x + wp.z;
	float d = sotto + (n(vec2(lungo * 0.6, 3.0)) - 0.5) * 0.7;
	vec3 c = mix(vec3(0.040, 0.030, 0.020), vec3(0.075, 0.050, 0.032), smoothstep(0.35, 0.5, d));
	c = mix(c, vec3(0.040, 0.033, 0.030), smoothstep(2.0, 2.3, d));
	c *= 0.75 + 0.5 * n(vec2(lungo * 2.6, wp.y * 3.4));
	c *= 1.0 + 0.45 * step(0.84, n(vec2(lungo * 1.7 + 9.0, wp.y * 2.1)));      // sassi
	ALBEDO = c * luce * smoothstep(9.0, 0.0, sotto);
}
