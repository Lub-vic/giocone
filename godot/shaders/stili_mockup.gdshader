shader_type canvas_item;
// Solo per i mockup di stile (stili_mockup.gd): filtri a tutto schermo su uno scatto del gioco. Luci e punti molto chiari
// (neve, lampi, fiamme) restano quelli originali; la luminosita' dell'immagine guida tratteggi, retini e ombre.
uniform sampler2D tex : filter_linear;
uniform int stile = 0;
uniform vec2 px = vec2(0.0007, 0.0012);

float luma(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
// luminosita' alzata: la scena e' notturna, senza questo tratteggi e retini diventano una macchia nera
float lum2(vec3 c) { return clamp(pow(luma(c), 0.55) * 1.25, 0.0, 1.0); }
float h21(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float edge(vec2 uv, float k) {
	float a = lum2(texture(tex, uv + px * k * vec2(-1, -1)).rgb);
	float b = lum2(texture(tex, uv + px * k * vec2(0, -1)).rgb);
	float c = lum2(texture(tex, uv + px * k * vec2(1, -1)).rgb);
	float d = lum2(texture(tex, uv + px * k * vec2(-1, 0)).rgb);
	float f = lum2(texture(tex, uv + px * k * vec2(1, 0)).rgb);
	float g = lum2(texture(tex, uv + px * k * vec2(-1, 1)).rgb);
	float h = lum2(texture(tex, uv + px * k * vec2(0, 1)).rgb);
	float i = lum2(texture(tex, uv + px * k * vec2(1, 1)).rgb);
	float gx = (c + 2.0 * f + i) - (a + 2.0 * d + g);
	float gy = (g + 2.0 * h + i) - (a + 2.0 * b + c);
	return length(vec2(gx, gy));
}
vec3 post(vec3 c, float n) { return floor(c * n + 0.5) / n; }
// cel che tiene la tinta: si riducono a livelli solo i chiari e gli scuri, il rapporto fra i canali resta quello del gioco
// pennellata: per ogni pixel si sceglie, fra 4 quadranti, la media di quello piu' uniforme: le facce dei poligoni si fondono, le sagome restano
vec3 kuw(vec2 uv, int r) {
	vec3 best = vec3(0.0);
	float bv = 1e9;
	for (int q = 0; q < 4; q++) {
		vec3 s = vec3(0.0);
		float sl = 0.0;
		float sl2 = 0.0;
		float n = 0.0;
		for (int i = 0; i < 7; i++) {
			for (int j = 0; j < 7; j++) {
				if (i > r || j > r) continue;
				vec2 d = vec2((q % 2 == 1) ? float(i) : -float(i), (q / 2 == 1) ? float(j) : -float(j));
				vec3 c = texture(tex, uv + px * d).rgb;
				float l = luma(c);
				s += c;
				sl += l;
				sl2 += l * l;
				n += 1.0;
			}
		}
		float v = sl2 / n - (sl / n) * (sl / n);
		if (v < bv) {
			bv = v;
			best = s / n;
		}
	}
	return best;
}
float edgeraw(vec2 uv, float k) {
	float a = luma(texture(tex, uv + px * k * vec2(-1, -1)).rgb);
	float b = luma(texture(tex, uv + px * k * vec2(0, -1)).rgb);
	float c = luma(texture(tex, uv + px * k * vec2(1, -1)).rgb);
	float d = luma(texture(tex, uv + px * k * vec2(-1, 0)).rgb);
	float f = luma(texture(tex, uv + px * k * vec2(1, 0)).rgb);
	float g = luma(texture(tex, uv + px * k * vec2(-1, 1)).rgb);
	float h = luma(texture(tex, uv + px * k * vec2(0, 1)).rgb);
	float i = luma(texture(tex, uv + px * k * vec2(1, 1)).rgb);
	return length(vec2((c + 2.0 * f + i) - (a + 2.0 * d + g), (g + 2.0 * h + i) - (a + 2.0 * b + c)));
}
vec3 celm(vec3 c, float n, float lift) {
	float l = max(luma(c), 0.02);
	float l2 = mix(l, lum2(c), lift);
	float q = floor(l2 * n + 0.5) / n;
	return clamp(clamp(c / l, 0.0, 1.8) * q, 0.0, 1.0);
}
vec3 cel(vec3 c, float n) {
	float l = max(luma(c), 0.02);
	float l2 = mix(l, lum2(c), 0.55);
	float q = floor(l2 * n + 0.5) / n;
	vec3 ch = clamp(c / l, 0.0, 1.8);
	return clamp(ch * q, 0.0, 1.0);
}
float bayer(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int m[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[y * 4 + x]) + 0.5) / 16.0;
}

void fragment() {
	vec2 uv = UV;
	vec2 p = uv / px;
	vec3 src = texture(tex, uv).rgb;
	float L = luma(src);
	float L2 = lum2(src);
	vec3 sl = clamp(src * (L2 / max(L, 0.03)), 0.0, 1.0);
	vec3 paper = vec3(0.93, 0.89, 0.80) * (0.92 + 0.08 * noise(p * 0.6));
	vec3 ink = vec3(0.07, 0.06, 0.09);
	vec3 o = src;
	if (stile == 1) {
		// cartoon: colori a pochi livelli, piu' saturi, contorno d'inchiostro
		vec3 q = cel(src, 4.0);
		q = mix(vec3(luma(q)), q, 1.15);
		o = mix(q, ink, smoothstep(0.12, 0.32, edge(uv, 1.0)));
	} else if (stile == 2) {
		// matita: linee tremolanti, colori slavati su carta
		vec2 w = vec2(noise(p * 0.12), noise(p * 0.12 + 7.0)) - 0.5;
		float e = edge(uv + w * px * 4.0, 1.5);
		vec3 wash = mix(paper, cel(src, 5.0), 0.55);
		float pen = smoothstep(0.08, 0.26, e) * (0.65 + 0.35 * noise(p * 0.9));
		o = mix(wash, vec3(0.16, 0.15, 0.18), pen);
	} else if (stile == 3) {
		// tratteggio: righe incrociate piu' fitte dove e' buio
		float d1 = abs(fract((p.x + p.y) / 11.0) - 0.5) * 2.0;
		float d2 = abs(fract((p.x - p.y) / 11.0) - 0.5) * 2.0;
		float d3 = abs(fract(p.y / 11.0) - 0.5) * 2.0;
		float t = 0.0;
		if (L2 < 0.80) t = max(t, step(d1, 0.28));
		if (L2 < 0.58) t = max(t, step(d2, 0.28));
		if (L2 < 0.36) t = max(t, step(d3, 0.34));
		t = max(t, smoothstep(0.2, 0.4, edge(uv, 1.0)));
		o = mix(paper * mix(vec3(1.0), src * 1.4, 0.25), ink, t * 0.9);
	} else if (stile == 4) {
		// xilografia: bianco e nero secco, grana irregolare
		float th = L2 + (noise(p * 0.35) - 0.5) * 0.22;
		float e = smoothstep(0.15, 0.35, edge(uv, 1.0));
		o = mix(ink, paper, step(0.5, th) * (1.0 - e));
	} else if (stile == 5) {
		// acquerello: colori sfumati, macchie, bordi che sbavano
		vec3 b = vec3(0.0);
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.785;
			b += texture(tex, uv + vec2(cos(a), sin(a)) * px * (3.0 + 2.0 * noise(p * 0.05))).rgb;
		}
		b /= 8.0;
		b = clamp(b * (lum2(b) / max(luma(b), 0.03)), 0.0, 1.0);
		b = mix(vec3(luma(b)), b, 0.8);
		float bl = noise(p * 0.05) * 0.15;
		o = mix(paper, cel(b, 6.0), 0.8) * (1.0 - bl) ;
		o = mix(o, ink * 3.0, smoothstep(0.2, 0.5, edge(uv, 2.0)) * 0.45);
	} else if (stile == 6) {
		// fumetto: colori piatti e retino a puntini nelle ombre
		vec2 r = vec2(p.x + p.y, p.x - p.y) * 0.7071 / 6.0;
		float dot_ = length(fract(r) - 0.5);
		float m = step(dot_, (1.0 - L2) * 0.7);
		vec3 q = cel(src, 5.0);
		q = mix(vec3(luma(q)), q, 1.1);
		o = mix(q, q * 0.3, m * step(L2, 0.7));
		o = mix(o, ink, smoothstep(0.18, 0.4, edge(uv, 1.0)));
	} else if (stile == 7) {
		// dither: palette gotica a poche tinte con trama a scacchi
		float lv = clamp(L2 * 5.0 + (bayer(p / 1.5) - 0.5) * 1.2, 0.0, 4.999);
		int idx = int(floor(lv));
		vec3 ramp[5] = vec3[5](vec3(0.03, 0.02, 0.06), vec3(0.17, 0.12, 0.25), vec3(0.38, 0.33, 0.50), vec3(0.70, 0.65, 0.72), vec3(0.97, 0.93, 0.88));
		o = ramp[idx];
		o = mix(o, o * (0.6 + sl * 0.9), 0.3);
	} else if (stile == 8) {
		// incisione: linee ondulate di spessore variabile, seppia
		float y = p.y + sin(p.x * 0.06 + p.y * 0.02) * 2.0;
		float v = abs(fract(y / 4.0) - 0.5) * 2.0;
		float t = step(v, clamp(1.1 - L2 * 1.15, 0.0, 1.0));
		vec3 sep = vec3(0.90, 0.82, 0.66);
		o = mix(sep, vec3(0.16, 0.09, 0.05), t);
		o = mix(o, ink, smoothstep(0.25, 0.5, edge(uv, 1.0)) * 0.6);
	}
	if (stile >= 10) {
		if (stile == 10) {
			o = celm(kuw(uv, 3), 6.0, 0.5);
		} else if (stile == 11) {
			o = celm(kuw(uv, 4), 5.0, 0.5);
			o = mix(o, ink, smoothstep(0.16, 0.34, edgeraw(uv, 2.0)) * 0.85);
		} else if (stile == 12) {
			vec3 k = kuw(uv, 6);
			o = celm(k, 4.0, 0.5) * (0.94 + 0.06 * noise(p * 0.4));
			o = mix(o, vec3(0.12, 0.08, 0.08), smoothstep(0.2, 0.4, edgeraw(uv, 3.0)) * 0.6);
		} else if (stile == 13) {
			o = celm(kuw(uv, 4), 5.0, 0.0);
			o = mix(o, ink, smoothstep(0.14, 0.3, edgeraw(uv, 2.0)) * 0.9);
		} else if (stile == 14) {
			o = celm(kuw(uv, 4), 5.0, 0.5);
			float d1 = abs(fract((p.x + p.y) / 9.0) - 0.5) * 2.0;
			float hx = step(d1, 0.3) * step(L2, 0.34);
			o = mix(o, ink, hx * 0.8);
			o = mix(o, ink, smoothstep(0.16, 0.34, edgeraw(uv, 2.0)) * 0.85);
		} else {
			vec3 k = celm(kuw(uv, 4), 6.0, 0.5);
			o = mix(vec3(luma(k)), k, 0.7) * 0.9 + paper * 0.1;
		}
	}
	// luci ed effetti (neve, lampi, fiamme, lune) restano quelli del gioco
	float keep = smoothstep(0.84, 0.96, L);
	COLOR = vec4(mix(o, src, keep), 1.0);
}
