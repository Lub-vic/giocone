shader_type spatial;
// Il velo del duello (duello_vista.gd): il buio bucato dalle luci, le onde d'urto, il lampo bianco, la luna e le due
// sagome nere contro il bianco dei colpi pesanti. Coordinate: UV dello schermo, raggi in parti dell'altezza.
render_mode unshaded, blend_premul_alpha, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec4 spot[24];      // centro, raggio, quanto apre il buio
uniform vec4 tint[24];      // colore, quanto ne aggiunge
uniform int count = 0;
uniform vec4 ring[4];       // centro, raggio, vita
uniform vec4 ring_col[4];
uniform int rings = 0;
uniform vec4 moon;          // centro, raggio, quanto si vede
uniform float aspect = 1.777;
uniform float dark = 0.0;
uniform vec3 night : source_color = vec3(0.0, 0.0, 0.01);
uniform float white = 0.0;
uniform float shadow = 0.0; // sagome: oltre "cut" tutto bianco, prima tutto nero
uniform float cut = 24.0;
uniform vec4 rim[2];        // dove sta un lottatore (centro, raggio) e da che parte arriva la luce (-1 o 1)
uniform vec4 rim_col[2];

float linear_at(vec2 uv, mat4 inv) {
	float raw = texture(depth_tex, uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	raw = raw * 2.0 - 1.0;
#endif
	vec4 view = inv * vec4(uv * 2.0 - 1.0, raw, 1.0);
	return -view.z / view.w;
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 p = uv * vec2(aspect, 1.0);
	float far = linear_at(uv, INV_PROJECTION_MATRIX);
	if (shadow > 0.5) {
		ALBEDO = far > cut ? vec3(0.2, 0.23, 0.34) : vec3(0.004, 0.004, 0.01);
		ALPHA = 1.0;
	} else {
		float open = 0.0;
		vec3 glow = vec3(0.0);
		for (int i = 0; i < count; i++) {
			float d = distance(p, spot[i].xy * vec2(aspect, 1.0)) / max(spot[i].z, 0.001);
			float k = clamp(1.0 - d, 0.0, 1.0);
			open = max(open, smoothstep(0.0, 0.75, k) * spot[i].w);
			glow += tint[i].rgb * tint[i].a * k * k;
		}
		for (int i = 0; i < rings; i++) {
			float d = abs(distance(p, ring[i].xy * vec2(aspect, 1.0)) - ring[i].z);
			glow += ring_col[i].rgb * ring[i].w * ring[i].w * 0.5 * clamp(1.0 - d / (0.003 + 0.012 * ring[i].w), 0.0, 1.0);
		}
		float shade = dark * (1.0 - open);
		// il filo di luce sul bordo delle due figure: dove accanto c'e' il vuoto
		for (int i = 0; i < 2; i++) {
			if (far < cut - 1.0 && distance(p, rim[i].xy * vec2(aspect, 1.0)) < rim[i].z) {
				vec2 off = vec2(rim[i].w / aspect, -1.0) * rim[i].z * 0.022;
				float gap = linear_at(uv + off, INV_PROJECTION_MATRIX) - far;
				float edge = smoothstep(0.7, 1.6, gap);
				glow += rim_col[i].rgb * edge * rim_col[i].a;
				shade *= 1.0 - edge;
			}
		}
		if (moon.w > 0.0) {
			float d = distance(p, moon.xy * vec2(aspect, 1.0)) / max(moon.z, 0.001);
			float sky = step(cut + 14.0, far);
			float disc = (1.0 - smoothstep(0.95, 1.05, d)) * sky;
			glow += (vec3(0.8, 0.85, 1.0) * disc + vec3(0.25, 0.32, 0.6) * clamp(1.0 - d / 5.0, 0.0, 1.0) * 0.5) * moon.w;
			shade *= 1.0 - disc * moon.w;
		}
		ALBEDO = mix(night * shade + glow, vec3(0.85, 0.88, 0.96), white);
		ALPHA = mix(shade, 1.0, white);
	}
}
