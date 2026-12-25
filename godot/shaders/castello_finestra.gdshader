shader_type spatial;
// LA LUCE DELLE FINESTRE GOTICHE sul pavimento di Castel Malora (castello.gd): il disegno della finestra, allungato dalla luna.
// tipo 0 = due lancette col quadrilobo, 1 = rosone della cappella. sagoma = l'ombra di chi sta davanti al vetro (e non c'e').
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, world_vertex_coords, shadows_disabled;

global uniform vec3 w3d_player;
global uniform vec3 w3d_curve;
uniform vec3 colore : source_color = vec3(0.35, 0.5, 0.85);
uniform float forza = 0.5;
uniform int tipo = 0;
uniform float sagoma = 0.0;
uniform int chi = 0;               // 0 = la bambina, 1 = un uomo alto col cilindro

void vertex() {
	vec2 d = VERTEX.xz - w3d_player.xz;
	float dist = length(d);
	VERTEX.y -= w3d_curve.x * dist * dist + smoothstep(w3d_curve.y, w3d_curve.z, dist) * 18.0;
}

// un arco a sesto acuto: x dal centro, y da 0 (base) in su; w mezza larghezza, h imposta. < 0 dentro
float lancetta(vec2 p, float w, float h) {
	float x = abs(p.x);
	if (p.y < h) {
		return max(x - w, -p.y);
	}
	return length(vec2(x + w, (p.y - h) * 0.62)) - 2.0 * w;
}

float righe(float v, float n, float s) {
	float f = abs(fract(v * n) - 0.5) * 2.0;
	return 1.0 - smoothstep(1.0 - s, 1.0, f);
}

float bambina(vec2 p) {      // p.x dal centro, p.y 0 = piedi, 1 = testa
	float d = length((p - vec2(0.0, 0.84)) * vec2(1.0, 0.42)) - 0.052;
	d = min(d, length((p - vec2(0.0, 0.9)) * vec2(0.8, 0.5)) - 0.05);                       // il fiocco
	float w = mix(0.17, 0.045, smoothstep(0.18, 0.74, p.y));
	d = min(d, max(abs(p.x) - w, max(0.18 - p.y, p.y - 0.76)));
	d = min(d, max(abs(abs(p.x) - 0.05) - 0.018, max(-p.y, p.y - 0.2)));
	d = min(d, max(abs(abs(p.x) - mix(0.15, 0.06, smoothstep(0.38, 0.72, p.y))) - 0.015, max(0.38 - p.y, p.y - 0.72)));
	return d;
}

float uomo(vec2 p) {
	float d = length((p - vec2(0.0, 0.8)) * vec2(1.0, 0.45)) - 0.05;
	d = min(d, max(abs(p.x) - 0.055, max(0.84 - p.y, p.y - 1.02)));
	d = min(d, max(abs(p.x) - 0.09, max(0.83 - p.y, p.y - 0.86)));
	d = min(d, max(abs(p.x) - mix(0.1, 0.13, smoothstep(0.0, 0.7, p.y)), max(-p.y, p.y - 0.72)));
	return d;
}

void fragment() {
	vec2 u = vec2(UV.x - 0.5, 1.0 - UV.y);      // y: 0 vicino al muro, 1 lontano
	float sf = 0.012 + 0.05 * u.y;              // piu' lontano dal vetro, piu' sfocata
	vec3 col = colore;
	float l = 0.0;
	if (tipo == 0) {
		for (int i = 0; i < 2; i++) {
			vec2 p = vec2(u.x - (i == 0 ? -0.22 : 0.22), u.y - 0.02);
			float d = lancetta(p, 0.17, 0.5);
			float vetro = 1.0 - smoothstep(-sf, sf * 0.4, d);
			float piombo = righe(p.x + p.y * 0.5, 7.0, 0.12 + sf) * righe(p.x - p.y * 0.5 + 0.07, 7.0, 0.12 + sf);
			l += vetro * mix(0.62, 1.0, piombo);
		}
		vec2 q = vec2(u.x, (u.y - 0.86) * 0.62);
		float lobo = 1e9;
		for (int i = 0; i < 4; i++) {
			float a = 1.5708 * float(i);
			lobo = min(lobo, length(q - vec2(cos(a), sin(a)) * 0.05) - 0.05);
		}
		l += 1.0 - smoothstep(-sf, sf * 0.4, lobo);
		vec2 o = vec2(u.x * 0.5, (u.y - 0.06) / 0.82);      // larga quanto tutta la finestra
		float omb = 1.0 - smoothstep(-0.012 - sf * 0.3, 0.012 + sf * 0.3, chi == 0 ? bambina(o) : uomo(o));
		l *= 1.0 - omb * sagoma * 0.93;
		l *= mix(1.0, 0.45, u.y);
	} else {
		vec2 q = u - vec2(0.0, 0.5);
		float r = length(q) * 2.0;
		float a = atan(q.y, q.x);
		float petali = 12.0;
		float fa = abs(fract(a / 6.28318 * petali) - 0.5) * 2.0;       // 1 sul raggio di pietra, 0 a meta' petalo
		float vano = 1.0 - smoothstep(0.78, 0.9, fa);
		float grande = vano * smoothstep(0.36, 0.4, r) * (1.0 - smoothstep(0.76, 0.8, r + 0.12 * fa * fa));
		float fb = abs(fract(a / 6.28318 * petali + 0.5) - 0.5) * 2.0;
		float orlo = 1.0 - smoothstep(0.055, 0.075, length(vec2((1.0 - fb) * 0.24, r - 0.9)));
		float cuore = 1.0 - smoothstep(0.2, 0.24, r + 0.07 * cos(a * 6.0));
		float id = mod(floor(a / 6.28318 * petali + petali), 3.0);
		vec3 rosso = vec3(0.75, 0.05, 0.1);
		vec3 blu = vec3(0.1, 0.18, 0.8);
		vec3 ambra = vec3(0.8, 0.45, 0.08);
		vec3 cp = id < 0.5 ? rosso : (id < 1.5 ? blu : ambra);
		col = cp * grande + rosso * 1.2 * cuore + blu * orlo;
		l = 0.9;
	}
	ALBEDO = col * l * forza * (0.96 + 0.04 * sin(TIME * 0.7 + UV.x * 5.0));
}
