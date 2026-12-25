shader_type spatial;
// MOCKUP: le figure ridisegnate a mano. Un foglio davanti alla camera legge quattro immagini delle sole figure
// (illuminata, colore e numero della parte, normale e distanza, posizione sulla parte) e le ripassa col segno scelto.
// stile: 0 come adesso, 1 contorno tremolante, 2 segno nervoso (Schiele), 3 puntasecca, 4 graffito, 5 colato (Bacon)
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled;

uniform sampler2D t_luce : filter_nearest, repeat_disable;
uniform sampler2D t_parte : filter_nearest, repeat_disable;
uniform sampler2D t_forma : filter_nearest, repeat_disable;
uniform sampler2D t_posto : filter_nearest, repeat_disable;
uniform sampler2D profondo : hint_depth_texture, filter_nearest, repeat_disable;
uniform int stile = 1;
uniform float scatto = 0.0;          // cambia a ogni ridisegno (7 volte al secondo)
uniform float ppm = 260.0;           // pixel per metro a un metro di distanza
uniform float grosso = 1.0;          // spessore generale

void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }

float h1(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
// rumore a spezzate: il segno cambia direzione di colpo, non a onde
float vs(vec2 p) { vec2 i = floor(p); vec2 f = fract(p);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
float lu(vec3 c) { return dot(c, vec3(0.3, 0.59, 0.11)); }
vec3 occhio(vec3 c) { return pow(max(c, vec3(0.0)), vec3(1.0 / 2.2)); }
vec3 lineare(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }

bool nera(vec3 c) { return max(c.r, max(c.g, c.b)) < 0.012; }

struct Punto { float a; vec3 col; float id; float lume; vec3 n; float z; };

Punto punto(vec2 p) {
	ivec2 q = clamp(ivec2(p), ivec2(0), textureSize(t_parte, 0) - 1);
	vec4 a = texelFetch(t_parte, q, 0);
	vec4 b = texelFetch(t_forma, q, 0);
	Punto o;
	o.a = step(0.5, a.a);
	o.lume = step(64.0, a.r);
	a.r -= o.lume * 64.0;
	o.id = floor(a.r * 0.5);
	a.r -= o.id * 2.0;
	o.col = a.rgb;
	o.n = vec3(b.rg * 2.0 - 1.0, 0.0);
	o.n.z = sqrt(max(1.0 - dot(o.n.xy, o.n.xy), 0.0));
	o.z = o.a > 0.5 ? b.b : 1000.0;
	return o;
}
vec4 luce_in(vec2 p) {
	ivec2 q = clamp(ivec2(p), ivec2(0), textureSize(t_luce, 0) - 1);
	vec4 c = texelFetch(t_luce, q, 0);
	return vec4(occhio(c.rgb), step(0.5, c.a));
}

// quanto e' un bordo il punto p, cercando a distanza r. x = sagoma, y = fra due parti, z = spigolo vivo. Fuori il colore di chi sta davanti
vec3 bordo(vec2 p, float r, float u, out vec3 col, out float z, out float lume) {
	Punto c = punto(p);
	vec3 e = vec3(0.0);
	z = c.z; lume = c.lume;
	vec4 viva = vec4(c.col, c.a > 0.5 && !nera(c.col) ? 1.0 : 0.0);
	float zv = viva.a > 0.5 ? c.z : 2000.0;
	col = c.col;
	for (int i = 0; i < 10; i++) {
		float an = float(i) * 0.6283;
		Punto s = punto(p + vec2(cos(an), sin(an)) * r);
		if (s.a < 0.5 && c.a < 0.5) continue;
		if (s.a != c.a) e.x += 0.1;
		else {
			float dz = abs(s.z - c.z);
			vec3 dc = abs(s.col - c.col);
			if (dz > 0.07 || (s.id != c.id && dc.r + dc.g + dc.b > 0.03)) e.y += 0.1;
			else if (dot(s.n, c.n) < 0.25) e.z += 0.1;
		}
		if (s.lume > 0.5) lume = 1.0;
		if (s.z < z - 0.004) { z = s.z; col = s.col; }
		if (s.a > 0.5 && s.lume < 0.5 && !nera(s.col) && s.z < zv - 0.004) { viva = vec4(s.col, 1.0); zv = s.z; }
	}
	if (viva.a > 0.5 && zv < z + 0.25) col = viva.rgb;      // orbite, bocche, cuciture: il segno e' della pelle attorno
	return e;
}

vec2 trema(vec2 p, float u, float passo, float amp, float seme, bool spezzato) {
	vec2 q = p / (passo * u) + seme * 13.7;
	vec2 a = spezzato ? vec2(vs(q), vs(q + 51.3)) : vec2(vn(q), vn(q + 51.3));
	return (a - 0.5) * 2.0 * amp * u;
}

// il colore del segno: quello della parte, piu' vivo; scuro sulle parti chiare, schiarito su quelle scure (mai nero)
vec3 inchiostro(vec3 c, float scuro, float chiaro) {
	c = occhio(c);
	float l = lu(c);
	c = max(mix(vec3(l), c, mix(0.35, 1.45, smoothstep(0.06, 0.24, l))), vec3(0.0));      // le parti nere danno un grigio freddo, non un colore acceso
	if (l < 0.12) chiaro *= 0.72;
	return l > 0.3 ? c * scuro : (c + 0.02) * (chiaro / max(l + 0.02, 0.05));
}

// una passata di segno: opacita e colore
vec4 segno(vec2 p, float u, float seme, float largo, float amp, float passo, float buchi, bool spezzato, float scuro, float chiaro, bool spigoli) {
	vec2 q = p + trema(p, u, passo, amp, seme, spezzato) + trema(p, u, 7.0, 0.5, seme + 3.0, false);
	float peso = vn(p / (34.0 * u) + seme * 7.1);                     // la mano calca e molla
	float r = max(largo * u * grosso * (0.35 + 1.3 * peso * peso * 1.6), 0.75);
	vec3 col; float z; float lume;
	vec3 e = bordo(q, r, u, col, z, lume);
	float forza = max(e.x, e.y);
	if (spigoli) forza = max(forza, e.z * step(0.45, vn(p / (15.0 * u) + seme)));
	forza = smoothstep(0.02, 0.24, forza);
	if (forza < 0.05 || lume > 0.5) return vec4(0.0);
	float grana = h1(floor(p / max(u * 1.1, 1.0)) + seme);
	if (vn(p / (22.0 * u) + seme * 3.3) + (grana - 0.5) * 0.25 < buchi) return vec4(0.0);
	return vec4(inchiostro(col, scuro, chiaro), forza);
}

vec4 sopra(vec4 sotto, vec3 c, float a) {
	float t = a + sotto.a * (1.0 - a);
	return vec4((c * a + sotto.rgb * sotto.a * (1.0 - a)) / max(t, 0.001), t);
}

// gli occhi scarabocchiati: giri di penna ossessivi attorno alla luce dell'occhio, dentro l'orbita
float giri(vec2 p, float u, float seme) {
	vec3 som = vec3(0.0);
	for (int j = 1; j <= 4; j++) for (int i = 0; i < 10; i++) {
		float an = (float(i) + float(j) * 0.5) * 0.6283;
		vec2 q = p + vec2(cos(an), sin(an)) * float(j) * 3.2 * u;
		if (punto(q).lume > 0.5) som += vec3(q, 1.0);
	}
	if (som.z < 0.5) return 0.0;
	vec2 dd = p - som.xy / som.z + trema(p, u, 9.0, 1.2, seme, true);
	float r = length(dd * vec2(1.0, 0.8)) / u;
	float g = abs(fract(r / 3.4 + atan(dd.y, dd.x) / 6.2832 + seme * 0.37) - 0.5) * 2.0;
	return smoothstep(0.62, 0.8, g) * step(2.5, r) * smoothstep(15.0, 11.0, r);
}

// solchi che girano attorno alla forma, attaccati alla parte (non scivolano quando si muove)
float solco(vec2 p, vec3 dir, float fitto, float quanto, float seme) {
	vec3 w = (texelFetch(t_posto, clamp(ivec2(p), ivec2(0), textureSize(t_posto, 0) - 1), 0).rgb - 0.5) * 4.0;
	float s = dot(w, dir) * fitto + (vn(w.xy * 14.0 + w.z * 9.0 + seme) - 0.5) * 1.3;
	float f = abs(fract(s) - 0.5) * 2.0;
	float taglio = vn(vec2(floor(s) * 7.3, dot(w, dir.zxy) * 22.0 + seme * 5.0));       // ogni solco comincia e finisce per conto suo
	return step(1.0 - quanto * (0.55 + 0.9 * taglio), f) * step(0.16, taglio + quanto * 0.3);
}

void fragment() {
	vec2 p = FRAGCOORD.xy;
	// distanza della figura piu' vicina nei dintorni: serve per dare al segno la stessa grana a ogni distanza
	float z = punto(p).z;
	for (int i = 0; i < 12; i++) {
		float an = float(i) * 0.5236 + 0.2;
		z = min(z, punto(p + vec2(cos(an), sin(an)) * (i % 2 == 0 ? 7.0 : 16.0)).z);
	}
	if (stile == 5) for (int i = 1; i < 14; i++) z = min(z, punto(p - vec2(0.0, float(i) * 5.0)).z);
	if (z > 900.0) discard;
	float u = clamp(ppm / z / 260.0, 0.3, 5.0);
	// il mondo davanti copre
	float d = texture(profondo, SCREEN_UV).r;
	vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	if (-vp.z / vp.w < z - 0.12) discard;

	float lontano = 1.0 - smoothstep(0.35, 0.7, ppm / z / 260.0);
	float s = scatto;
	vec4 o = vec4(0.0);
	if (stile == 0) {
		o = luce_in(p);
	} else if (stile == 1) {
		o = luce_in(p + trema(p, u, 26.0, 1.6, s, false));
		vec4 a = segno(p, u, s + 1.0, 1.7, 2.0, 24.0, 0.12, false, 0.42, 0.5, true);
		vec4 b = segno(p + vec2(1.5, -1.0) * u, u, s + 9.0, 0.9, 3.4, 32.0, 0.42, false, 0.55, 0.42, false);
		if (b.a > 0.0) o = sopra(o, b.rgb, 0.75 * b.a);
		if (a.a > 0.0) o = sopra(o, a.rgb, 0.95 * a.a);
	} else if (stile == 6 || stile == 7 || stile == 8) {
		// il corpo sotto la bozza: tinta data in fretta, fuori registro, che non arriva ai bordi; i tratti li fa tratto_bozza.gd
		float s0 = floor(s * 0.25);
		vec2 q = p + (trema(p, u, 34.0, 4.5, s0, false) + trema(p, u, 11.0, 1.2, s0 + 3.0, true)) * (1.0 - lontano * 0.6);
		Punto c = punto(q);
		vec4 l = luce_in(q);
		if (c.a > 0.5) {
			vec2 qf = p + vec2(-5.0, 3.0) * u + trema(p, u, 24.0, 5.0, s0 + 8.0, true);
			vec4 lf = luce_in(qf);
			float secco = vn(vec2(p.x * 0.012 + p.y * 0.024, (p.y - p.x * 0.5) * 0.16) / u + s0) * 0.8 + vn(p / (2.5 * u)) * 0.2;
			vec3 fondo = l.rgb * vec3(0.4, 0.4, 0.47) + vec3(0.012, 0.012, 0.02);
			o = vec4(fondo, 1.0);
			if (stile == 6 && lontano > 0.5) o.rgb = l.rgb;
			else if (stile == 6) { if (lf.a > 0.5) o.rgb = mix(fondo, lf.rgb, smoothstep(0.16, 0.24, secco)); }
			else if (stile == 7 && lontano < 0.5) {
				vec3 cc = occhio(c.col);
				float tono = clamp(lu(l.rgb) / max(lu(cc), 0.06), 0.0, 1.3);
				float g1 = solco(q, normalize(vec3(0.45, 1.0, 0.3)), 46.0 * clamp(u / 1.1, 1.0, 1.9), clamp(tono * 0.8 - 0.05, 0.0, 0.72), s0);
				o.rgb = mix(l.rgb * 0.42 + vec3(0.01, 0.01, 0.018), mix(cc, l.rgb, 0.4) * 1.12, g1 * step(0.2, secco));
			}
			else if (stile == 7) o.rgb = l.rgb;
			else { o.a = lf.a > 0.5 ? smoothstep(0.3, 0.5, secco) * 0.55 + 0.3 : 0.3; o.rgb = mix(fondo, l.rgb, 0.45); }
			if (c.lume > 0.5) { o.rgb = l.rgb * 1.1; o.a = 1.0; }
			else if (nera(c.col)) o.rgb = mix(vec3(0.02, 0.018, 0.028), vec3(0.5, 0.43, 0.39), giri(p, u, floor(s * 0.5)) * 0.8);
		}
	} else if (stile == 2) {
		vec2 q = p + trema(p, u, 20.0, 2.0, s, true);
		Punto c = punto(q);
		vec4 l = luce_in(q);
		if (c.a > 0.5) {
			// fondo spento, e sopra la tempera fuori registro che non arriva ai bordi
			vec3 fondo = l.rgb * vec3(0.52, 0.5, 0.56);
			vec2 qf = p + vec2(-4.0, 2.5) * u + trema(p, u, 16.0, 3.0, 4.0, true);
			Punto cf = punto(qf);
			vec4 lf = luce_in(qf);
			vec3 w = texelFetch(t_posto, clamp(ivec2(q), ivec2(0), textureSize(t_posto, 0) - 1), 0).rgb * 4.0;
			float macchia = vn(w.xy * 9.0 + w.z * 7.0 + c.id * 3.0);
			float secco = vn(vec2(p.x * 0.05 + p.y * 0.22, p.y * 0.05 - p.x * 0.02) / u + 5.0);
			o = vec4(fondo, 1.0);
			if (cf.a > 0.5 && macchia * 0.35 + secco * 0.65 > 0.33) {
				vec3 t = lf.rgb * 1.12;
				float g = lu(t);
				t = mix(t, vec3(1.25, 0.62, 0.5) * g, smoothstep(0.66, 0.74, macchia) * 0.3);      // lividi rossi
				t = mix(t, vec3(0.72, 1.02, 0.86) * g, smoothstep(0.32, 0.24, macchia) * 0.28);       // e verdi
				o.rgb = t;
			}
			if (c.lume > 0.5) o.rgb = l.rgb;
			else if (nera(c.col)) o.rgb = mix(o.rgb, vec3(0.42, 0.36, 0.33), giri(p, u, s) * 0.8);
		}
		vec4 a = segno(p, u, s * 0.5 + 1.0, 1.5, 3.0, 17.0, 0.16, true, 0.3, 0.52, true);
		vec4 b = segno(p, u, s + 5.0, 0.8, 5.5, 26.0, 0.36, true, 0.38, 0.44, false);
		vec4 e = segno(p, u, s + 14.0, 0.6, 8.0, 40.0, 0.52, true, 0.45, 0.4, false);
		if (e.a > 0.0) o = sopra(o, e.rgb, 0.8 * e.a);
		if (b.a > 0.0) o = sopra(o, b.rgb, 0.85 * b.a);
		if (a.a > 0.0) o = sopra(o, a.rgb, a.a);
	} else if (stile == 3 || stile == 4) {
		vec2 q = p + trema(p, u, 22.0, 1.3, s, true);
		Punto c = punto(q);
		vec4 l = luce_in(q);
		if (c.a > 0.5) {
			vec3 cc = occhio(c.col);
			float tono = clamp(lu(l.rgb) / max(lu(cc), 0.06), 0.0, 1.3);
			float fitto = 34.0 / max(1.0, 1.0 / max(u, 0.5));
			vec3 d1 = normalize(vec3(0.18, 1.0, 0.12));
			vec3 d2 = normalize(vec3(0.8, 0.55, -0.35));
			float t0 = floor(s * 0.34);
			if (stile == 3) {
				vec3 carta = mix(l.rgb, cc, 0.45);
				vec3 ink = inchiostro(c.col, 0.24, 0.34);
				float g1 = solco(q, d1, fitto, clamp(1.02 - tono, 0.0, 0.62), t0);
				float g2 = solco(q, d2, fitto * 0.9, clamp(0.72 - tono, 0.0, 0.5), t0 + 4.0);
				o = vec4(mix(carta, ink, max(g1, g2) * 0.88), 1.0);
			} else {
				vec3 nero = cc * 0.2 + vec3(0.02, 0.022, 0.035);
				float chiaro = max(lu(cc), 0.0);
				vec3 graffio = max(mix(vec3(chiaro), cc, mix(0.35, 1.25, smoothstep(0.06, 0.24, chiaro))), vec3(0.0)) * (chiaro < 0.3 ? 0.42 / max(chiaro, 0.05) : 1.1);
				float g1 = solco(q, d1, fitto, clamp(tono * 0.72 - 0.12, 0.0, 0.7), t0);
				float g2 = solco(q, d2, fitto * 0.8, clamp(tono * 0.8 - 0.42, 0.0, 0.45), t0 + 4.0);
				o = vec4(mix(nero, graffio, max(g1, g2) * mix(0.55, 1.0, clamp(tono, 0.0, 1.0))), 1.0);
			}
			if (c.lume > 0.5) o.rgb = l.rgb * 1.1;
			else if (nera(c.col)) o.rgb = mix(vec3(0.03, 0.028, 0.04), stile == 3 ? vec3(0.34, 0.29, 0.27) : vec3(0.5, 0.44, 0.4), max(giri(p, u, s), max(o.r, o.g) > 0.16 ? 0.35 : 0.0) * 0.85);
		}
		float sc = stile == 3 ? 0.2 : 1.15;
		vec4 a = segno(p, u, s * 0.5 + 1.0, stile == 3 ? 1.25 : 1.0, 1.8, 20.0, 0.14, true, sc, stile == 3 ? 0.36 : 0.55, stile == 3);
		vec4 b = segno(p, u, s + 6.0, 0.6, 3.6, 30.0, 0.45, true, sc, 0.42, false);
		if (b.a > 0.0) o = sopra(o, b.rgb, 0.7 * b.a);
		if (a.a > 0.0) o = sopra(o, a.rgb, 0.95 * a.a);
	} else {
		// pittura fresca trascinata: pennellate larghe, volto strisciato, colature sotto i bordi
		float s2 = floor(s * 0.3);
		vec2 f = trema(p, u, 38.0, 7.0, s2, false);
		vec2 v = normalize(vec2(0.55, 0.85));
		vec3 som = vec3(0.0); float n = 0.0; float best = 0.0;
		float setola = vn(vec2((dot(p, vec2(-v.y, v.x)) + f.x * 0.5) / (1.6 * u), dot(p, v) / (30.0 * u) + s2));
		for (int i = -5; i <= 5; i++) {
			vec4 l = luce_in(p + f * 0.45 + v * float(i) * 1.5 * u * (0.3 + setola * 1.3));
			if (l.a > 0.5) { float w = 1.0 + 5.0 * lu(l.rgb); som += l.rgb * w; n += w; best += 1.0; }
		}
		if (best > 3.0) o = vec4(som / n * (0.72 + 0.5 * setola), 1.0);
		else {
			float cx = floor((p.x + (vn(vec2(p.y / (13.0 * u), floor(p.x / (9.0 * u)))) - 0.5) * 5.0 * u) / (1.7 * u));
			float lungo = pow(h1(vec2(cx, 7.0)), 4.0) * 62.0 * u;
			for (int i = 1; i <= 12; i++) {
				float dy = lungo * float(i) / 12.0;
				vec4 l = luce_in(p - vec2(0.0, dy));
				if (l.a > 0.5) { o = vec4(l.rgb * 0.75, 1.0); break; }
			}
		}
		Punto c = punto(p);
		if (c.lume > 0.5) o = vec4(luce_in(p).rgb, 1.0);
		vec4 a = segno(p, u, s2 + 2.0, 1.5, 4.0, 30.0, 0.4, false, 0.35, 0.4, false);
		if (a.a > 0.0) o = sopra(o, a.rgb, 0.75 * a.a);
	}
	if (o.a < 0.02) discard;
	ALBEDO = lineare(o.rgb);
	ALPHA = o.a;
}
