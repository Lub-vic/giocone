shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, world_vertex_coords;
// Zone a terra delle reazioni del Cronotone (reazioni.gd). Tinte basse e sporche, per stare nel mondo gotico.
// tipo: 0 fuoco, 1 acqua, 2 elettricita, 3 vento, 4 magnete, 5 vapore, 6 acqua elettrificata, 7 scudo temporale dei campioni

uniform int tipo = 0;
uniform float alfa = 1.0;
uniform float t = 0.0;

// Sta sul terreno a ogni fotogramma: quota e curvatura si calcolano qui, da dov'e' Kilgore ADESSO. Cotte nella forma quando la
// zona nasceva, bastava spostarsi e meta' finiva sotto terra
global uniform vec3 w3d_player;
global uniform vec3 w3d_curve;       // x = curvatura, y = inizio bolla, z = fine bolla
global uniform sampler2D w3d_elev : filter_linear;
global uniform vec4 w3d_elev_info;
uniform bool segue = true;

void vertex() {
	if (segue) {
		if (w3d_elev_info.z > 0.0) {
			VERTEX.y += textureLod(w3d_elev, clamp(VERTEX.xz * w3d_elev_info.xy, vec2(0.0), vec2(1.0)), 0.0).r * w3d_elev_info.z;
		}
		float dist = length(VERTEX.xz - w3d_player.xz);
		VERTEX.y -= w3d_curve.x * dist * dist + smoothstep(w3d_curve.y, w3d_curve.z, dist) * 18.0;
		VERTEX += normalize(CAMERA_POSITION_WORLD - VERTEX) * 0.35;      // verso la camera lungo lo sguardo: a schermo non si sposta, ma zolle e dossi non la bucano
	}
}

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 q = floor(UV * 26.0) / 26.0;       // a quadretti, come il resto del gioco
	float r = length(q);
	float ang = atan(q.y, q.x);
	float rumore = n(q * 4.0 + vec2(t * 0.7, -t * 1.1));
	float bordo = smoothstep(1.0, 0.72, r + (rumore - 0.5) * 0.45);
	vec3 col = vec3(0.0);
	float a = 0.0;
	if (tipo == 0) {
		float f = n(q * 6.0 + vec2(0.0, t * 3.5)) * 0.65 + n(q * 11.0 - vec2(t * 2.0, 0.0)) * 0.35;
		col = mix(vec3(0.35, 0.05, 0.02), vec3(1.0, 0.45, 0.08), smoothstep(0.35, 0.7, f));
		col = mix(col, vec3(1.0, 0.85, 0.45), smoothstep(0.7, 0.85, f));
		a = bordo * (0.45 + 0.5 * f);
	} else if (tipo == 1 || tipo == 6) {
		float onda = sin(r * 18.0 - t * 4.0 + rumore * 3.0);
		col = mix(vec3(0.04, 0.07, 0.11), vec3(0.22, 0.34, 0.46), smoothstep(0.6, 1.0, onda));
		a = bordo * 0.72;
		if (tipo == 6) {
			float arco = smoothstep(0.04, 0.0, abs(n(q * 5.0 + floor(t * 12.0) * 1.7) - 0.5));
			col = mix(col, vec3(0.6, 0.74, 0.9), arco);
			a = max(a, arco * bordo);
		}
	} else if (tipo == 2) {
		float arco = smoothstep(0.045, 0.0, abs(n(q * 4.0 + floor(t * 16.0) * 2.3) - 0.5));
		col = vec3(0.55, 0.68, 0.85);
		a = bordo * arco * 0.85;
	} else if (tipo == 3) {
		float scia = smoothstep(0.55, 0.9, n(vec2(ang * 3.0 + r * 4.0 - t * 9.0, r * 7.0 - t * 5.0)));
		col = vec3(0.46, 0.46, 0.45);
		a = bordo * scia * 0.6 * smoothstep(0.1, 0.4, r);
	} else if (tipo == 4) {
		float anello = smoothstep(0.7, 1.0, sin(r * 22.0 + t * 9.0));
		col = vec3(0.33, 0.22, 0.45);
		a = bordo * (anello * 0.45 + 0.1);
	} else {
		float sbuffo = n(q * 3.0 + vec2(t * 0.8, t * 0.5)) * 0.6 + n(q * 7.0 - vec2(t, 0.0)) * 0.4;
		col = vec3(0.36, 0.38, 0.43);
		a = bordo * smoothstep(0.25, 0.75, sbuffo) * 0.6;
	}
	if (tipo == 7) {
		float anello = smoothstep(0.14, 0.04, abs(length(UV) - 0.82));
		float tacche = step(0.25, fract(atan(UV.y, UV.x) * 1.91 + t * 0.6));
		col = vec3(0.2, 0.34, 0.55);
		a = anello * (0.3 + 0.45 * tacche);
	}
	ALBEDO = col;
	ALPHA = a * alfa;
}
