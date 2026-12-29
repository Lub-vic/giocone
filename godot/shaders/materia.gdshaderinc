// LA MATERIA (grafica nuova, scripts/materia.gd): grana e rilievo a pixel di ogni materiale, uguali per case, oggetti e
// suolo. materia = 0: tutto come prima. Il rilievo sposta la normale, quindi chiaro e scuro li fanno solo le luci vere.
global uniform float materia;
global uniform float materia_bagnato;      // quanto e' bagnato il mondo (pioggia)
global uniform float materia_grana;        // pixel dipinti per cella (Materia.PIXEL): 28 = piu' fini di quelli dello schermo, 12 = quadretti ben visibili
global uniform float materia_morbida;      // 0 = com'e'; 1 = luce avvolgente, trame tenui, tinte pastose (Materia.morbida)
#define MT_TEXEL materia_grana

// un triangolo visto di taglio puo' dare una direzione nulla: normalizzata darebbe un pixel non valido, che il bagliore spalma in una palla bianca
vec3 mt_norma(vec3 v) { float q = dot(v, v); return q > 1e-20 ? v * inversesqrt(q) : vec3(0.0, 0.0, 1.0); }

float mt_h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float mt_vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mt_h(i), mt_h(i + vec2(1, 0)), f.x), mix(mt_h(i + vec2(0, 1)), mt_h(i + vec2(1, 1)), f.x), f.y);
}

// un vento solo per tutto (scripts/vento.gd): xy verso, z forza (1 = normale, 0 = al chiuso), w quanto ha camminato la raffica
global uniform vec4 vento;
float vento_raffica(vec2 p) { return smoothstep(0.30, 0.85, mt_vn(vec2(dot(p, vento.xy) * 0.07 - vento.w, dot(p, vec2(-vento.y, vento.x)) * 0.05))); }

// la grana dei pezzi veri (piazzetta_materia.gdshader): c = pixel della superficie, y lungo la discesa
float mt_coccio(vec2 c) { return mt_vn(c * 0.3) * 0.5 + mt_h(c) * 0.22 + 0.2; }
float mt_legno(vec2 c) {
	float piega = mt_vn(c.yx * vec2(0.05, 0.09)) * 5.0;
	return 0.5 + 0.35 * sin((c.x + piega) * 1.9) * mt_vn(c.yx * vec2(0.09, 0.4)) - step(0.90, mt_vn(c.yx * vec2(0.07, 0.9) + 31.0)) * 0.6;
}

// q: posto sulla superficie (x lungo la fila o la vena, y verso il basso o di traverso). Ritorna x = altezza, y = tono
vec2 mt_grana(int m, vec2 q) {
	if (m == 4) {                                   // tegole a file sfalsate, col dorso curvo e il bordo che sporge
		float r = floor(q.y / 0.60);
		float x = q.x / 0.50 + 0.5 * mod(r, 2.0) + (mt_h(vec2(r, 3.0)) - 0.5) * 0.3;
		vec2 id = vec2(floor(x), r);
		float s = mt_h(id + 5.0);
		float fy = fract(q.y / 0.60 + (s - 0.5) * 0.12);
		float fx = fract(x) * 2.0 - 1.0;
		float bordo = smoothstep(1.0, 0.82, abs(fx));
		return vec2((0.25 + 0.55 * fy) * (0.45 + 0.55 * bordo) + (1.0 - fx * fx) * 0.35 + s * 0.12,
			(0.72 + 0.42 * s) * mix(0.55, 1.0, bordo) * mix(0.6, 1.0, smoothstep(0.0, 0.22, fy)) * (0.86 + 0.28 * mt_vn(q * 6.0)) * (s > 0.965 ? 0.5 : 1.0));
	}
	if (m == 1) {                                   // muratura: pietre a corsi, spigoli smussati
		float r = floor(q.y / 0.56);
		float x = q.x / 0.98 + 0.5 * mod(r, 2.0) + (mt_h(vec2(r, 9.0)) - 0.5) * 0.7;
		vec2 id = vec2(floor(x), r);
		vec2 f = vec2(fract(x) * 0.98, fract(q.y / 0.56) * 0.56);
		float e = min(min(f.x, 0.98 - f.x), min(f.y, 0.56 - f.y));
		float k = smoothstep(0.015, 0.11, e + (mt_vn(q * 5.0) - 0.5) * 0.05);
		return vec2(k * 0.75 + mt_vn(q * 6.0) * 0.25, mix(0.42, 0.74 + 0.5 * mt_h(id), k));
	}
	if (m == 3) {                                   // assi con la vena
		float a = q.y / 0.40;
		float s = mt_h(vec2(floor(a), 2.0));
		float e = min(fract(a), 1.0 - fract(a));
		float k = smoothstep(0.02, 0.14, e);
		float v = 0.5 + 0.5 * sin((q.y * 9.0 + mt_vn(vec2(q.x * 0.7, q.y * 1.5 + s * 9.0)) * 6.0));
		return vec2(k * 0.5 + v * 0.16, mix(0.45, 0.82 + 0.34 * s, k) * (0.86 + 0.24 * v));
	}
	if (m == 5) {                                   // paglia
		float v = mt_vn(vec2(q.x * 6.0, q.y * 1.1)) * 0.65 + mt_vn(vec2(q.x * 2.6, q.y * 0.7 + 8.0)) * 0.35;
		return vec2(v, 0.62 + 0.7 * v);
	}
	if (m == 2) {                                   // intonaco: macchie larghe, crepe, colature
		float n = mt_vn(q * 1.3) * 0.6 + mt_vn(q * 5.0) * 0.4;
		float cr = 1.0 - smoothstep(0.0, 0.03, abs(mt_vn(q * 1.1 + 50.0) - 0.5));
		float cola = smoothstep(0.55, 0.85, mt_vn(vec2(q.x * 4.0, q.y * 0.25)));
		return vec2(n * 0.5 - cr * 0.35 + 0.35, (0.80 + 0.34 * n) * (1.0 - cr * 0.4) * (1.0 - cola * 0.28));
	}
	float n = mt_vn(q * 1.9) * 0.55 + mt_vn(q * 5.3 + 7.0) * 0.45;      // roccia e tutto il resto
	return vec2(n * (m == 6 ? 0.9 : 0.4), mix(1.0, 0.68 + 0.64 * n, m == 6 ? 1.0 : 0.7));
}

// il tono medio di mt_grana (misurato): si divide per questo, cosi' nessun materiale scurisce o schiarisce
float mt_media(int m) {
	return m == 4 ? 0.80 : m == 1 ? 0.86 : m == 3 ? 0.88 : m == 5 ? 0.97 : m == 2 ? 0.90 : m == 6 ? 1.0 : 1.0;
}

// dove cade la pietra della cella g: file sfalsate e mosse a caso
vec2 mt_seme(vec2 g) {
	return vec2(0.5 * mod(g.y, 2.0), 0.0) + 0.5 + (vec2(mt_h(g), mt_h(g + 57.3)) - 0.5) * 0.62;
}

// ciottoli: ogni pietra e' intera, bombata, storta e affondata a modo suo nella terra (dal 28 dic: prima erano facce piane con le
// fughe pulite, sembrava un piastrellato). x = quanto sporge dal terreno in quel punto (sotto zero c'e' terra), yz = pendenza,
// w = sorte della pietra; ce = il suo centro: e' li' che si decide se c'e' o no, cosi' sul bordo non ci sono pietre tagliate
vec4 mt_ciottoli(vec2 w, float cella, out vec2 ce) {
	vec2 p = w / cella + (vec2(mt_vn(w * 1.3 + 3.0), mt_vn(w * 1.3 + 61.0)) - 0.5) * 0.62 + (vec2(mt_vn(w * 4.6), mt_vn(w * 4.6 + 27.0)) - 0.5) * 0.16;
	vec2 n = floor(p);
	vec2 mg = n;
	vec2 mr = vec2(0.0);
	float md = 8.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 g = n + vec2(float(i), float(j));
		vec2 r = g + mt_seme(g) - p;
		float d = dot(r, r);
		if (d < md) { md = d; mr = r; mg = g; }
	}
	float id = mt_h(mg + 3.7);
	float som = 0.0;
	vec2 verso = vec2(0.0);
	for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) {
		if (i == 0 && j == 0) { continue; }
		vec2 g = mg + vec2(float(i), float(j));
		vec2 r = g + mt_seme(g) - p;
		vec2 dr = normalize(r - mr);
		float k = exp(-20.0 * dot(0.5 * (mr + r), dr));      // minimo morbido fra i lati: gli angoli vengono tondi
		som += k;
		verso += dr * k;
	}
	float ed = -log(som) / 20.0;
	verso /= som;
	float fondo = mt_h(mg + 11.0);
	vec2 pende = vec2(mt_h(mg + 21.0), mt_h(mg + 33.0)) - 0.5;      // ognuna affonda dalla sua parte
	float terra = mt_vn(w * 0.7 + 5.0) * 0.45 + mt_vn(w * 2.9 + 15.0) * 0.33 + mt_vn(w * 8.5) * 0.22;      // la terra arriva dove vuole
	float alt = ed - 0.035 - 0.15 * fondo * fondo - max(terra - 0.36, 0.0) * 0.42 + dot(pende, mr) * 0.34;
	ce = w + mr * cella;
	return vec4(alt, verso * (1.0 - smoothstep(0.02, 0.36, ed)) * 0.62 + pende * 0.40, id);
}

// il ciuffo di fronde piu' vicino: ritorna la distanza dal suo centro; lf = la sua sorte
float mt_foglia(vec3 p, out vec3 lf) {
	vec3 b = floor(p - 0.5);
	float md = 8.0;
	for (int i = 0; i < 8; i++) {
		vec3 g = b + vec3(float(i & 1), float((i >> 1) & 1), float(i >> 2));
		vec3 h = fract(mod(g, 289.0) * vec3(0.1031, 0.1030, 0.0973));
		h += dot(h, h.yxz + 33.33);
		h = fract((h.xxy + h.yxx) * h.zyx);
		vec3 r = g + 0.2 + 0.6 * h - p;
		float d = dot(r, r);
		if (d < md) { md = d; lf = h; }
	}
	return sqrt(md);
}

// luce vera su una superficie: diffusa piu' il riflesso (piu' liscio = piu' stretto e forte)
vec3 mt_riflesso(vec3 n, vec3 l, vec3 v, float rug) {
	vec3 h = normalize(l + v);
	float a = max(rug * rug, 0.03);
	float nh = clamp(dot(n, h), 0.0, 1.0);
	float d = nh * nh * (a * a - 1.0) + 1.0;
	return vec3(min(a * a / (3.14159 * d * d), 12.0) * 0.006 * clamp(dot(n, l), 0.0, 1.0));
}
