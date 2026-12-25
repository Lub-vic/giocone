shader_type spatial;
// Versione a cell shading (prova) del Barone Aracron. Colore e normali arrivano sfumati da faccia a faccia (cel_colossi.gd):
// qui si tagliano in tinte nette, cosi' i bordi delle macchie seguono la forma e non i poligoni. I dettagli sono segni
// disegnati: crepe e scheggiature nella pietra, graffi lungo i tubi.
render_mode cull_disabled;
#include "res://shaders/cel_colossi.gdshaderinc"

uniform float luce_propria = 0.0;
instance uniform float testa = 0.0;      // 1 = i pezzi della testa: piu' chiari e caldi del corpo; -1 = i tubi, sempre metallo
varying vec3 lpos;

void vertex() {
	lpos = VERTEX;
}

vec3 h33(vec3 p) { p = fract(p * vec3(.1031, .1030, .0973)); p += dot(p, p.yxz + 33.33); return fract((p.xxy + p.yxx) * p.zyx); }
float vn3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h33(i).x, h33(i + vec3(1, 0, 0)).x, f.x), mix(h33(i + vec3(0, 1, 0)).x, h33(i + vec3(1, 1, 0)).x, f.x), f.y),
		mix(mix(h33(i + vec3(0, 0, 1)).x, h33(i + vec3(1, 0, 1)).x, f.x), mix(h33(i + vec3(0, 1, 1)).x, h33(i + vec3(1, 1, 1)).x, f.x), f.y), f.z);
}

// quanto si e' lontani dal confine fra due blocchi: vicino a zero c'e' la crepa
float crepa(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	float a = 9.0;
	float b = 9.0;
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
		vec3 g = vec3(float(x), float(y), float(z));
		float d = length(g + h33(i + g) - f);
		if (d < a) { b = a; a = d; } else if (d < b) { b = d; }
	}
	return b - a;
}

void fragment() {
	vec3 nf = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	vec3 n = normalize(NORMAL);
	if (dot(n, nf) < 0.0) n = -n;
	NORMAL = n;
	vec3 c = COLOR.rgb;
	vec3 fuori = c * luce_propria;
	if (luce_propria <= 0.0) {
		vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
		float m = max(c.r, max(c.g, c.b));
		float l = dot(c, vec3(0.3, 0.59, 0.11));
		bool pietra = (m - min(c.r, min(c.g, c.b))) / max(m, 0.001) < 0.34 && l < 0.34 && testa > -0.5;
		float mosso = (vn3(lpos * 5.0) - 0.5) * 0.16;
		if (pietra) {
			// tre valori e basta: sopra in luce, davanti a mezzo tono, sotto e nelle cavita' quasi nero
			vec3 chiara = mix(vec3(0.040, 0.054, 0.076), vec3(0.043, 0.051, 0.064), testa);
			vec3 mezza = mix(vec3(0.016, 0.022, 0.033), vec3(0.024, 0.028, 0.035), testa);
			vec3 scura = mix(vec3(0.004, 0.006, 0.010), vec3(0.004, 0.005, 0.008), testa);
			float luna = dot(wn, normalize(vec3(0.0, 1.0, 0.0))) * 0.75 + n.x * -0.45;
			float cavo = 1.0 - smoothstep(0.012, 0.030, l);      // le cavita' dipinte nel modello restano buie
			float v = luna + mosso - cavo * 0.9;
			c = v > 0.42 ? chiara : (v > -0.28 ? mezza : scura);
			// quattro toni invece di tre: un passaggio in piu' fra mezzo tono e ombra, cosi' la pietra non sembra ritagliata
			if (v <= 0.02 && v > -0.28) c = mix(scura, mezza, 0.55);
			// il colore dipinto e la grana tornano sotto le tinte: materia, non cartone
			c *= mix(1.0, clamp(l / 0.035, 0.55, 1.6), 0.45) * (0.84 + 0.32 * h33(floor(lpos * 70.0)).x) * (0.88 + 0.24 * vn3(lpos * 13.0));
			// il muschio, solo in cima
			if (wn.y + mosso * 1.5 > 0.62 && vn3(lpos * 2.3 + 11.0) > 0.42) c = mix(vec3(0.018, 0.028, 0.016), vec3(0.028, 0.042, 0.022), step(0.80, wn.y)) * (0.8 + 0.4 * h33(floor(lpos * 70.0)).x);
			// poche crepe grandi
			float k = crepa(lpos * 1.35 + (vn3(lpos * 5.0) - 0.5) * 0.35);
			if (k < 0.030 && vn3(lpos * 1.1 + 21.0) > 0.52) c = scura;
			// il bagliore degli occhi sulla pietra attorno: due fasce
			float d = min(length(lpos - vec3(-0.1457, 1.6457, 0.8463)), length(lpos - vec3(0.3002, 1.4997, 1.0196))) + mosso * 0.25;
			fuori = testa * vec3(1.0, 0.36, 0.08) * (step(d, 0.42) * 0.012 + step(d, 0.27) * 0.035) * step(-0.28, v);
		} else {
			c = l > 0.34 ? c * 1.0 : min(cel_tinta(c, 0.05), vec3(0.16)) * 0.70 * (0.88 + 0.24 * h33(floor(lpos * 70.0)).x);
		}
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	AO = 0.6;
	METALLIC = 0.0;
	float bordo = step(0.93, 1.0 - clamp(dot(n, VIEW), 0.0, 1.0)) * step(0.80, 1.0 - abs(dot(nf, VIEW)));      // un filo freddo e netto sulla sagoma, come le figure
	EMISSION = c * 0.34 + vec3(0.07, 0.12, 0.16) * bordo * step(luce_propria, 0.0) + fuori;
}

// la forma e' gia' nei tre valori: le luci vere fanno solo ombra portata e mezza luce, cosi' non spuntano schegge chiare
void light() {
	DIFFUSE_LIGHT += (0.35 + 0.65 * step(0.05, dot(NORMAL, LIGHT))) * ATTENUATION * LIGHT_COLOR / PI;
	DIFFUSE_LIGHT = min(DIFFUSE_LIGHT, vec3(0.85));
}
