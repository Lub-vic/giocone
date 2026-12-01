shader_type spatial;
// L'onda del rintocco: aria che si piega in anelli di luce. Un fronte netto, due echi dietro e un velo che sale,
// sfilacciato dal rumore. La maglia e' un anello di raggio 1: UV.x gira, UV.y e' il profilo (0 coda, 1 fronte),
// UV2.x dice se e' il velo verticale.
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform float radius = 1.0;
uniform float trail = 1.0;        // lunghezza della scia, in unita' del mondo
uniform float height = 1.0;       // quanto sale il velo
uniform float strength = 1.0;
uniform float tm = 0.0;
uniform vec4 bounds = vec4(-10.0, 10.0, -10.0, 10.0);   // il tetto: oltre non si disegna
uniform vec3 core : source_color = vec3(1.0, 0.96, 0.82);
uniform vec3 glow : source_color = vec3(1.0, 0.62, 0.2);

varying vec2 plan;
varying float wall;

float h2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0)), f.x), f.y);
}

void vertex() {
	wall = UV2.x;
	vec2 dir = normalize(VERTEX.xz);
	float rough = (vn(vec2(UV.x * 46.0, tm * 5.0)) - 0.5) * trail * 0.12;
	float r = wall > 0.5 ? radius + rough : max(0.0, radius - (1.0 - UV.y) * trail + rough);
	VERTEX.xz = dir * r;
	VERTEX.y = wall > 0.5 ? UV.y * height * (0.65 + 0.7 * vn(vec2(UV.x * 70.0 - tm * 3.0, 3.0))) : 0.0;
	plan = VERTEX.xz;
}

void fragment() {
	if (plan.x < bounds.x || plan.x > bounds.y || plan.y < bounds.z || plan.y > bounds.w) {
		discard;
	}
	float a;
	float hot;
	if (wall > 0.5) {
		float streak = pow(vn(vec2(UV.x * 150.0, UV.y * 2.0 - tm * 7.0)), 2.0);
		a = pow(1.0 - UV.y, 2.2) * (0.25 + 1.1 * streak);
		hot = pow(1.0 - UV.y, 6.0);
	} else {
		float front = smoothstep(0.9, 0.975, UV.y) * (1.0 - smoothstep(0.985, 1.0, UV.y));
		float echo = smoothstep(0.62, 0.66, UV.y) * (1.0 - smoothstep(0.66, 0.72, UV.y)) * 0.55
				+ smoothstep(0.34, 0.38, UV.y) * (1.0 - smoothstep(0.38, 0.44, UV.y)) * 0.3;
		float haze = pow(UV.y, 3.0) * 0.28 * (0.5 + vn(vec2(UV.x * 90.0, UV.y * 8.0 - tm * 4.0)));
		a = front * 1.25 + echo + haze;
		hot = front;
	}
	ALBEDO = mix(glow, core, hot) * a * strength;
	ALPHA = clamp(a * strength, 0.0, 1.0);
}
