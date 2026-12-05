shader_type spatial;
// Il contorno dei personaggi disegnati: un guscio gonfiato in pixel sullo schermo, spinto dietro la figura,
// spessore che cambia e trema a scatti. "passata" 0 = la linea principale; 1 = la seconda linea ripassata
// e spezzata, che si vede solo col pastello a cera (disegno_stile = 1).
render_mode unshaded, cull_disabled, fog_disabled;

global uniform float disegno_stile;
global uniform float disegno_contorno;      // 0 = niente contorno (Ctrl+F8 in gioco, CONTORNO nel laboratorio)

uniform int passata = 0;
uniform float spessore = 3.5;          // pixel della figura vista a 4 metri (si adatta alla distanza)
uniform float boil = 0.012;
uniform float fps = 7.0;
uniform float spinta = 0.04;           // quanto sta dietro la figura

vec3 h3(vec3 p) { p = fract(p * vec3(.1031, .1030, .0973)); p += dot(p, p.yxz + 33.33); return fract((p.xxy + p.yxx) * p.zyx); }
float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }

varying float seed;

void vertex() {
	float st = round(disegno_stile);
	seed = float(passata);
	if ((passata == 1 && st != 1.0) || disegno_contorno < 0.5) {
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);      // fuori dallo schermo: questa linea non c'e'
	} else {
		float fr0 = floor(TIME * fps);
		float fr = fr0 + seed * 17.0;
		VERTEX += (h3(VERTEX * 9.0 + fr0 * 3.1) - 0.5) * boil + (h3(VERTEX * 5.0 + fr) - 0.5) * boil * seed;
		vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
		v.xyz += normalize(v.xyz) * spinta;
		vec4 c = PROJECTION_MATRIX * v;
		vec3 nv = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		vec2 d = (PROJECTION_MATRIX * vec4(nv, 0.0)).xy;
		d = d / max(length(d), 1e-4);
		float width = st == 1.0 ? (passata == 1 ? 1.5 : 2.0) : spessore;
		float wob = st == 1.0 ? (passata == 1 ? 1.4 : 1.2) : 1.0;
		float w = width * (1.0 - wob * 0.5 + wob * h3(VERTEX * 3.0 + fr).x);
		vec2 off = passata == 1 ? vec2(-2.0, 2.0) : vec2(0.0);
		// gli spessori sono pixel del campione (figura vista a 4 metri): sullo schermo crescono e calano con la figura
		float px = c.w * 2.0 / (VIEWPORT_SIZE.y * abs(PROJECTION_MATRIX[1][1]));
		float sc = c.w > 0.05 ? clamp(0.0054 / px, 0.0, 3.0) : 0.0;      // dietro o troppo vicino alla camera: niente linea
		c.xy += (d * (sc > 0.0 ? max(w * sc, 1.6) : 0.0) + off * sc) * 2.0 / VIEWPORT_SIZE * c.w;
		POSITION = c;
	}
}

void fragment() {
	float st = round(disegno_stile);
	if (seed > 0.5) {
		float k = max(VIEWPORT_SIZE.y / 440.0, 0.5);
		float fr = floor(TIME * fps) + 7.0;
		vec2 fc = FRAGCOORD.xy / k;
		float n = vn(fc * vec2(0.09, 0.35) + fr * 5.3) * 0.7 + h1(floor(fc * 0.5) + fr) * 0.3;
		if (n < 0.35) discard;
	}
	ALBEDO = st == 1.0 ? vec3(0.006, 0.0045, 0.008) : vec3(0.0);      // lineare: quasi nero
}
