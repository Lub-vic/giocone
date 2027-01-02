shader_type spatial;
// Suolo del mondo aperto, disegnato per pixel: grana di terra, ciuffi d'erba, sassolini con contorno e sentieri dal bordo netto e curvo
// (la distanza dal sentiero viene da una mappa globale; il bordo e' irregolare ma sempre definito, mai sfumato).
render_mode cull_disabled, world_vertex_coords, specular_disabled, diffuse_lambert;

#include "materia.gdshaderinc"
global uniform float materia_pozze;      // quanto sono piene le pozzanghere (scripts/materia.gd)

global uniform vec3 w3d_player;
global uniform float cel_shading;       // 1 = cell shading (menu debug)
global uniform sampler2D w3d_elev : filter_linear;
global uniform vec4 w3d_elev_info;
global uniform vec4 w3d_side_cut;

uniform float curve = 0.017;
uniform float fade_a = 54.0;
uniform float fade_b = 72.0;
uniform float boost = 1.0;
uniform float sat_k = 1.0;
uniform float hero_glow = 1.0;
uniform float floor_min = 0.62;
uniform vec4 lamps[16];
uniform vec3 lamp_col[16];
uniform sampler2D gmap : filter_linear, repeat_disable;   // R = distanza con segno dal bordo (0.5 = bordo, scala 8 unita'); G = selciato: 0 terra, 0.6 a chiazze, 1 pieno; B = acqua (0.5 = riva, distanza in celle); A = quanto e' fiume
uniform sampler2D nmap : filter_linear, repeat_disable, hint_default_black;   // R terra, G erba, B macchie (rumori -1..1), A bioma (indice / 255)
uniform vec3 piazza = vec3(0.0);           // lo spiazzo del falo' lastricato (grafica nuova): centro in celle, raggio
uniform sampler2D tracce : filter_linear, repeat_enable, hint_default_transparent;      // i segni nel suolo (scripts/tracce.gd): R orma, G sangue, A bruciato
uniform float tracce_lato = 40.0;
uniform float neve = 0.0;                  // neve posata (0..1)
uniform vec2 map_off = vec2(0.0);   // da coordinate del mondo a celle della mappa (nel gioco 0; la vista dell'editor sta spostata)
uniform vec2 gmap_inv = vec2(0.0005, 0.0007);              // 1 / dimensioni della mappa (celle)

varying vec3 wpos;
varying float acqua_v;

float elev(vec2 p) {
	if (w3d_elev_info.z <= 0.0) {
		return 0.0;
	}
	vec2 uv = clamp(p * w3d_elev_info.xy, vec2(0.0), vec2(1.0));
	return textureLod(w3d_elev, uv, 0.0).r * w3d_elev_info.z;
}

void vertex() {
	if (textureSize(gmap, 0).x > 8) {      // la riva scende piano nell'acqua: il reticolo (-0.5 nelle caselle d'acqua) la tagliava a gradini neri
		float riva = textureLod(gmap, (VERTEX.xz + map_off) * gmap_inv, 0.0).b;
		VERTEX.y = mix(VERTEX.y < -0.3 ? -0.08 : VERTEX.y, -0.40, smoothstep(0.50, 1.0, riva));
	}
	VERTEX.y += elev(VERTEX.xz);
	wpos = VERTEX;
	vec2 d = VERTEX.xz - w3d_player.xz;
	float dist = length(d);
	float f = smoothstep(fade_a, fade_b, dist);
	VERTEX.y -= curve * dist * dist + f * 18.0;
}

float hsh(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hsh(i), hsh(i + vec2(1.0, 0.0)), f.x), mix(hsh(i + vec2(0.0, 1.0)), hsh(i + vec2(1.0, 1.0)), f.x), f.y);
}

// sassolino: ritorna x = copertura (1 dentro), y = contorno scuro (1 nel bordo)
vec2 pebble(vec2 w, float cell, float density, float rmin, float rmax, float seed) {
	vec2 c = floor(w / cell);
	vec2 f = fract(w / cell);
	float h = hsh(c + seed);
	if (h > density) {
		return vec2(0.0);
	}
	vec2 ctr = vec2(0.28 + 0.44 * hsh(c + seed + 4.4), 0.28 + 0.44 * hsh(c + seed + 5.5));
	float r = (rmin + (rmax - rmin) * hsh(c + seed + 6.6)) / cell;
	vec2 q = (f - ctr) * vec2(1.0, 1.0 + 0.5 * hsh(c + seed + 7.7));
	float dd = length(q);
	float aa = 1.6 / (cell * 27.0);
	return vec2(1.0 - smoothstep(r - aa, r + aa, dd), smoothstep(r - aa, r + aa, dd) * (1.0 - smoothstep(r + 0.03 / cell, r + 0.03 / cell + aa, dd)) * 0.6);
}

// sassi poligonali: celle di Voronoi con punti totalmente casuali (niente reticolo), bordo = distanza esatta dal confine fra due celle
// ritorna x = copertura (1 dentro il sasso), y = contorno scuro, z = id casuale del sasso (per variare il colore)
vec3 stones(vec2 w, float scale, float density, float gap, float seed) {
	vec2 p = w * scale;
	p += (vec2(vnoise(p * 0.7 + seed), vnoise(p * 0.7 + seed + 9.1)) - 0.5) * 0.55;     // deforma le celle: forme e dimensioni mai uniformi
	vec2 n = floor(p);
	vec2 f = fract(p);
	vec2 mg = vec2(0.0);
	vec2 mr = vec2(0.0);
	float md = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = vec2(0.5) + (vec2(hsh(n + g + seed), hsh(n + g + seed + 17.3)) - 0.5) * 0.92;
			vec2 r = g + o - f;
			float d = dot(r, r);
			if (d < md) {
				md = d;
				mr = r;
				mg = g;
			}
		}
	}
	float ed = 8.0;
	for (int j = -2; j <= 2; j++) {
		for (int i = -2; i <= 2; i++) {
			vec2 g = mg + vec2(float(i), float(j));
			vec2 o = vec2(0.5) + (vec2(hsh(n + g + seed), hsh(n + g + seed + 17.3)) - 0.5) * 0.92;
			vec2 r = g + o - f;
			vec2 dr = r - mr;
			if (dot(dr, dr) > 0.00001) {
				ed = min(ed, dot(0.5 * (mr + r), normalize(dr)));
			}
		}
	}
	float id = hsh(n + mg + seed + 3.7);
	if (id > density) {
		return vec3(0.0, 0.0, id);
	}
	float aa = max(fwidth(ed) * 1.1, 0.025);
	float cover = smoothstep(gap, gap + aa, ed);
	float rim = smoothstep(gap - 0.07, gap, ed) * (1.0 - cover);
	return vec3(cover, rim * 0.6, id / max(density, 0.001));
}


// soglia netta (un pixel di sfumatura) su un campo continuo: macchie dal contorno curvo, mai a celle
float cut(float v, float t) {
	float aa = max(fwidth(v), 0.004);
	return smoothstep(t - aa, t + aa, v);
}

int bio_cell(ivec2 c) {
	ivec2 sz = textureSize(nmap, 0);
	return int(texelFetch(nmap, clamp(c * 2 + 1, ivec2(0), sz - 1), 0).a * 255.0 + 0.5);
}

// bioma nel punto: vince quello che pesa di piu' fra le 4 celle vicine (confine in diagonale, non a scalini)
int biome_at(vec2 p) {
	vec2 g = p - 0.5;
	ivec2 i = ivec2(floor(g));
	vec2 f = fract(g);
	ivec4 id = ivec4(bio_cell(i), bio_cell(i + ivec2(1, 0)), bio_cell(i + ivec2(0, 1)), bio_cell(i + ivec2(1, 1)));
	vec4 k = vec4((1.0 - f.x) * (1.0 - f.y), f.x * (1.0 - f.y), (1.0 - f.x) * f.y, f.x * f.y);
	int best = id.x;
	float top = 0.0;
	for (int n = 0; n < 4; n++) {
		float s = dot(k, vec4(equal(id, ivec4(id[n]))));
		if (s > top) {
			top = s;
			best = id[n];
		}
	}
	return best;
}

// rumore a tre scale, ognuna ruotata: nessun reticolo riconoscibile
float strati(vec2 p) {
	mat2 r1 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	mat2 r2 = mat2(vec2(0.28, -0.96), vec2(0.96, 0.28));
	return vnoise(p) * 0.55 + vnoise(r1 * p * 2.3 + 17.0) * 0.29 + vnoise(r2 * p * 5.1 + 43.0) * 0.16;
}

// grana fine e continua (mai a quadretti): 0..1 attorno a 0.5
float grana(vec2 w) {
	mat2 r1 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	return vnoise(r1 * w * 8.3) * 0.6 + vnoise(w.yx * 15.7 + 31.0) * 0.4;
}

// roccia viva: strati inclinati che seguono la quota, creste chiare, crepe scure e licheni
vec3 roccia(vec2 w, float quota, vec3 tinta) {
	vec2 pieghe = vec2(strati(w * 0.45), strati(w * 0.45 + 61.0)) - 0.5;
	float banco = strati(vec2(dot(w, vec2(0.32, 0.21)) + pieghe.x * 2.6, quota * 1.7 + pieghe.y * 3.4));
	if (materia > 0.5) {      // grafica nuova: banchi sottili e spaccature corte che scendono, mai righe chiuse a ricciolo
		float cost = dot(w, vec2(0.83, -0.56));
		float corr = quota * 3.4 + dot(w, vec2(0.30, 0.42)) + pieghe.y * 1.6;
		float ban = floor(corr);
		float gradino = fract(corr);
		vec3 k = tinta * (0.60 + 0.34 * mt_vn(vec2(ban * 7.3, cost * 0.35)) + 0.22 * mt_vn(w * 1.3 + 9.0));
		k *= 1.0 - 0.34 * (1.0 - smoothstep(0.0, 0.20, gradino)) * smoothstep(0.30, 0.62, mt_vn(vec2(cost * 0.8, ban * 3.1)));
		float sp = fract(cost * 0.9 + mt_vn(vec2(cost * 2.0, corr * 1.3)) * 0.5 + ban * 0.37);
		k *= 1.0 - 0.38 * (1.0 - smoothstep(0.0, 0.07, abs(sp - 0.5))) * step(0.60, mt_vn(vec2(floor(cost * 0.9 + ban * 0.37) * 5.7, ban * 9.1)));
		return k * (0.86 + 0.28 * mt_vn(w * 7.0));
	}
	float massa = strati(w * 0.8 + pieghe * 2.0 + 9.0);
	vec3 c = tinta * (0.62 + 0.5 * banco + 0.35 * massa);
	float fessura = abs(strati(w * 0.7 + pieghe * 3.0 + 27.0) - 0.5);
	c *= 1.0 - 0.55 * (1.0 - smoothstep(0.008, 0.035, fessura));
	float fine = abs(strati(w * 1.9 - pieghe * 2.0 + 90.0) - 0.47);
	c *= 1.0 - 0.28 * (1.0 - smoothstep(0.006, 0.028, fine));
	c = mix(c, tinta * vec3(0.72, 0.86, 0.66), 0.35 * smoothstep(0.62, 0.74, strati(w * 1.3 + 140.0)));
	return c * (0.9 + 0.2 * grana(w));
}

// quanto si e' lontani dalla crepa di lava piu' vicina (fonderie): 0 = in mezzo alla crepa
// pend: di quanto cresce per ogni passo di mondo (grafica nuova), cosi' il rilievo si ricava senza rifare il conto
float crepa(vec2 w, out vec2 pend) {
	pend = vec2(0.0);
	if (materia > 0.5) {
		// grafica nuova: la crosta si e' spaccata a zolle storte. Le crepe si allargano, si chiudono e muoiono: mai un filo uguale
		vec2 q = w * 0.34 + (vec2(mt_vn(w * 0.45 + 3.0), mt_vn(w * 0.45 + 47.0)) - 0.5) * 1.5 + (vec2(mt_vn(w * 1.9 + 11.0), mt_vn(w * 1.9 + 71.0)) - 0.5) * 0.34;
		vec2 b = floor(q);
		float f1 = 9.0;
		float f2 = 9.0;
		vec2 r1 = vec2(1.0, 0.0);
		vec2 r2 = vec2(1.0, 0.0);
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 g = b + vec2(float(i), float(j));
				vec2 r = g + 0.12 + 0.76 * vec2(hsh(g + 3.7), hsh(g + 91.3)) - q;
				float d = dot(r, r);
				if (d < f1) { f2 = f1; r2 = r1; f1 = d; r1 = r; } else if (d < f2) { f2 = d; r2 = r; }
			}
		}
		float aperta = smoothstep(0.30, 0.78, mt_vn(w * 0.21 + 61.0) * 0.7 + mt_vn(w * 0.8 + 9.0) * 0.3);
		pend = (r1 / max(sqrt(f1), 0.001) - r2 / max(sqrt(f2), 0.001)) * (0.30 * 0.34);
		return max(sqrt(f2) - sqrt(f1), 0.0) * 0.30 + mix(0.020, -0.012, aperta);
	}
	return abs(vnoise(w * 0.5 + 70.0) + (vnoise(w * 1.9) - 0.5) * 0.18 - 0.5);
}

// cenere: croste bombate, col labbro rialzato lungo le crepe (k = distanza dalla crepa)
float forma_crosta(float k) {
	return smoothstep(0.012, 0.055, k) * 1.5 - smoothstep(0.05, 0.16, k) * 0.7;
}

// il rilievo proprio di ogni bioma (grafica nuova): solo forma, la luce la fanno le luci vere
float forma_bioma(vec2 w, int bio) {
	if (bio == 5) {      // neve: dune basse che il vento ha tirato
		return mt_vn(w * vec2(0.55, 0.95) + 4.0) * 3.2 + mt_vn(w * vec2(1.3, 2.6)) * 0.9;
	}
	if (bio == 2) {      // sottobosco: gobbe di radici e muschio
		return mt_vn(w * 0.9 + 7.0) * 1.5;
	}
	if (bio == 3) {      // fango: conche larghe
		return mt_vn(w * 0.6 + 2.0) * 1.8;
	}
	return 0.0;
}

vec3 ground_base(vec2 w, out int bio, out float crack, out vec2 crack_p) {
	crack = 1.0;
	crack_p = vec2(0.0);
	vec3 nz = texture(nmap, w * gmap_inv).rgb * 2.0 - 1.0;
	float rag = (vnoise(w * 1.4 + 71.0) - 0.5) * 0.14 + (vnoise(w * 4.7 + 29.0) - 0.5) * 0.06;     // orli frastagliati
	float a = nz.r + rag;
	float v = nz.g + rag;
	float s = nz.b + rag;
	vec3 c = vec3(0.115, 0.1, 0.092);
	c = mix(c, vec3(0.06, 0.05, 0.05), 0.3 * cut(-a, 0.18) + 0.3 * cut(-a, 0.42));
	c = mix(c, vec3(0.16, 0.14, 0.12), 0.22 * cut(a, 0.3) + 0.18 * cut(a, 0.5));
	c = mix(c, vec3(0.08, 0.105, 0.07), 0.35 * cut(v, 0.12) + 0.4 * cut(v, 0.4));
	c = mix(c, vec3(0.11, 0.05, 0.045), 0.3 * cut(s, 0.62));
	vec2 warp = (vec2(vnoise(w * 0.22 + 300.0), vnoise(w * 0.22 - 300.0)) - 0.5) * 3.0 + (vec2(vnoise(w * 1.1), vnoise(w * 1.1 + 53.0)) - 0.5) * 0.9;
	bio = biome_at(w + warp);
	if (bio < 1 || bio > 6) {
		return c;
	}
	vec3 o;
	if (bio == 1) {          // cimitero: terra grigio-blu, muschio e licheni pallidi
		c = mix(c, vec3(0.10, 0.12, 0.17), 0.55);
		o = vec3(0.10, 0.115, 0.15);
		o = mix(o, vec3(0.085, 0.15, 0.11), 0.7 * cut(v, 0.22));
		o = mix(o, vec3(0.2, 0.22, 0.25), 0.6 * cut(a, 0.42));
	} else if (bio == 2) {   // foresta: sottobosco, lettiera di aghi e muschio
		c = mix(c, vec3(0.05, 0.12, 0.06), 0.6);
		o = vec3(0.055, 0.1, 0.05);
		o = mix(o, vec3(0.13, 0.09, 0.055), 0.8 * cut(-a, 0.1));
		o = mix(o, vec3(0.035, 0.15, 0.06), 0.7 * cut(v, 0.3));
	} else if (bio == 3) {   // palude: fango e pozze scure
		c = mix(c, vec3(0.06, 0.14, 0.12), 0.65);
		o = vec3(0.055, 0.1, 0.085);
		o = mix(o, vec3(0.085, 0.065, 0.05), 0.8 * cut(-a, 0.15));
		o = mix(o, vec3(0.03, 0.08, 0.1), max(cut(s, 0.45), cut(vnoise(w * 0.6 + 8.0) + rag, 0.76)));
	} else if (bio == 4) {   // cattedrale: altopiano di terra grigia, roccia che affiora, ghiaia ed erba magra
		c = mix(c, vec3(0.15, 0.14, 0.17), 0.5);
		float suolo = strati(w * 0.5 + 200.0);
		o = mix(vec3(0.105, 0.095, 0.1), vec3(0.165, 0.152, 0.155), smoothstep(0.3, 0.7, suolo));
		vec3 ghiaia = stones(w + 3.1, 2.4, 0.42 * smoothstep(0.45, 0.65, strati(w * 0.3 + 77.0)), 0.1, 61.0);
		o = mix(o, o * 0.55, ghiaia.y);
		o = mix(o, vec3(0.2, 0.19, 0.205) * (0.75 + 0.4 * ghiaia.z), ghiaia.x * 0.75);
		float affiora = strati(w * 0.22 + 310.0) + rag * 0.5;
		float fuori = smoothstep(0.56, 0.6, affiora);
		o *= 1.0 - 0.35 * smoothstep(0.52, 0.56, affiora) * (1.0 - fuori);      // l'ombra ai piedi della roccia
		if (fuori > 0.01) {
			o = mix(o, roccia(w, 0.0, vec3(0.185, 0.178, 0.2)), fuori);
		}
		o = mix(o, vec3(0.07, 0.1, 0.055), 0.7 * cut(v, 0.28) * (1.0 - fuori * 0.8));
	} else if (bio == 5) {   // vetta: neve, ombre azzurre e ghiaccio
		c = mix(c, vec3(0.50, 0.58, 0.68), 0.75);
		o = vec3(0.78, 0.84, 0.91);
		o = mix(o, vec3(0.6, 0.7, 0.84), 0.7 * cut(-a, 0.2));
		o = mix(o, vec3(0.5, 0.74, 0.9), 0.7 * cut(s, 0.42));
	} else {                 // fonderie: cenere, lastroni e crepe di lava
		c = mix(c, vec3(0.16, 0.06, 0.04), 0.6);
		o = vec3(0.065, 0.055, 0.06);
		o = mix(o, vec3(0.11, 0.09, 0.095), 0.8 * cut(a, 0.3));
		crack = crepa(w, crack_p);
		if (materia > 0.5) {      // la crosta si scalda verso la crepa
			o = mix(o, vec3(0.15, 0.050, 0.028), 0.6 * (1.0 - smoothstep(0.012, 0.035, crack)));
			o *= 0.86 + 0.28 * smoothstep(0.02, 0.10, crack);      // le zolle sono piu' chiare al centro
		}
		o = mix(o, vec3(0.95, 0.32, 0.06), 1.0 - cut(crack, 0.016));
	}
	return mix(c, o, 0.92);
}

// distanza dal bordo della strada (o della piazza del falo') e quanto e' lastricato, senza sfrangiature: serve al centro delle pietre
vec2 lastrico(vec2 p) {
	vec4 g = textureLod(gmap, p * gmap_inv, 0.0);
	vec2 o = vec2((g.r - 0.5) * 8.0, g.g);
	if (piazza.z > 0.0) {
		float dp = length((p - piazza.xy) * vec2(1.0, 1.15)) - piazza.z + (vnoise(p * 0.45 + 13.0) - 0.5) * 4.2;
		o = vec2(min(o.x, dp * 0.6), max(o.y, 1.0 - smoothstep(-0.2, 0.6, dp)));
	}
	return o;
}

void fragment() {
	vec3 fn = mt_norma(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(fn, VIEW) < 0.0) {
		fn = -fn;
	}
	NORMAL = fn;
	acqua_v = 0.0;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(fn, 0.0)).xyz);
	vec2 w = wpos.xz + map_off;
	vec2 mt_g = vec2(0.0);      // la pendenza del rilievo (materia)
	float mt_r = 0.95;
	if (materia > 0.5) {
		// con la camera a terra un punto dipinto diventava un quadrone: da vicino la grana si infittisce, dall'alto resta quella
		float px = max(min(length(dFdx(w)), length(dFdy(w))), 0.0005);
		float te = MT_TEXEL * exp2(clamp(floor(log2(0.75 / (px * MT_TEXEL))), 0.0, 4.0));
		w = (floor(w * te) + 0.5) / te;
		float g0 = mt_vn(w * 2.1) + mt_vn(w * 5.5) * 0.5;
		mt_g = (vec2(mt_vn((w + vec2(0.083, 0.0)) * 2.1) + mt_vn((w + vec2(0.083, 0.0)) * 5.5) * 0.5, mt_vn((w + vec2(0.0, 0.083)) * 2.1) + mt_vn((w + vec2(0.0, 0.083)) * 5.5) * 0.5) - g0) * 0.6;
	}
	int bio = 0;
	float kr = 1.0;
	vec2 kr_p = vec2(0.0);
	vec3 col = ground_base(w, bio, kr, kr_p) * 0.82;
	float lava = 0.0;
	vec2 acqua_g = vec2(0.0);      // increspatura dell'acqua
	if (materia > 0.5) {
		if (bio == 6) {
			float k0 = forma_crosta(kr);
			mt_g += vec2(forma_crosta(kr + kr_p.x * 0.083) - k0, forma_crosta(kr + kr_p.y * 0.083) - k0) * 1.3;
		} else if (bio >= 2 && bio != 4) {
			float f0 = forma_bioma(w, bio);
			mt_g += vec2(forma_bioma(w + vec2(0.083, 0.0), bio) - f0, forma_bioma(w + vec2(0.0, 0.083), bio) - f0) * 1.3;
		}
		if (bio == 6) {
			// non tutte le crepe sono vive: dove la lava si e' freddata resta la spaccatura
			float cal = smoothstep(0.38, 0.62, mt_vn(w * 0.16 + 33.0) * 0.75 + mt_vn(w * 0.5) * 0.25);
			lava = (1.0 - smoothstep(0.002, 0.017, kr)) * cal;
			float cuore = 1.0 - smoothstep(-0.008, 0.006, kr);      // giallo solo dove e' larga, rosso cupo sull'orlo, crosta che ci galleggia
			float crosta = smoothstep(0.50, 0.62, mt_vn(w * 3.1 + TIME * 0.05) * 0.6 + mt_vn(w * 7.0) * 0.4);
			vec3 fusa = mix(vec3(0.42, 0.075, 0.02), vec3(0.86, 0.33, 0.06), cuore) * (1.0 - 0.72 * crosta);
			lava *= 1.0 - 0.6 * crosta;
			col = mix(col, mix(vec3(0.030, 0.020, 0.019), fusa, cal), 1.0 - smoothstep(0.010, 0.017, kr));
		}
	}

	// --- terra: grana a tre toni (pixel piccoli ma definiti)
	float gr = grana(w);
	col *= 1.0 - 0.13 * smoothstep(0.42, 0.3, gr) + 0.13 * smoothstep(0.62, 0.74, gr);
	// --- erba: ciuffi a trattini dove il suolo e' verdastro
	float green = clamp((col.g - max(col.r, col.b)) * 22.0, 0.0, 1.0);
	{
		vec2 bc = floor(w / 0.3);
		vec2 bf = fract(w / 0.3);
		float bh = hsh(bc + 7.3);
		// solo dove c'e' erba: sulla neve e sulla roccia i trattini, uno per cella, disegnavano una griglia di puntini
		if (materia < 0.5 && bh < (0.1 + 0.65 * green) * (1.0 - smoothstep(0.2, 0.3, col.b))) {
			vec2 c = vec2(0.3 + 0.4 * hsh(bc + 1.1), 0.3 + 0.4 * hsh(bc + 2.2));
			float ang = 1.57 + (hsh(bc + 3.3) - 0.5) * 1.3;
			vec2 dir = vec2(cos(ang), sin(ang));
			vec2 dv = (bf - c) * 0.3;
			float along = dot(dv, dir);
			float across = abs(dot(dv, vec2(-dir.y, dir.x)));
			if (abs(along) < 0.075 && across < 0.016) {
				col = mix(col * 0.55, col * (1.35 + 0.5 * green), step(0.0, along));
			}
		}
	}
	// --- sassolini sparsi, con contorno scuro
	vec3 pb = stones(w, 2.2, 0.1, 0.27, 9.1);
	col = mix(col, col * 0.4, pb.y);
	col = mix(col, vec3(0.2, 0.19, 0.2) * (0.8 + 0.4 * pb.z), pb.x * 0.7);

	float ripido = 0.0;
	// --- rilievo: le salite si vedono dall'alto (luce da nord-ovest) e i pendii ripidi diventano roccia
	{
		vec2 e2 = vec2(2.4);
		float hl = elev(wpos.xz - vec2(e2.x, 0.0));
		float hr = elev(wpos.xz + vec2(e2.x, 0.0));
		float hu = elev(wpos.xz - vec2(0.0, e2.y));
		float hd = elev(wpos.xz + vec2(0.0, e2.y));
		vec2 gd = vec2(hr - hl, hd - hu) / (2.0 * e2.x);
		float slope = length(gd);
		float lit = 1.0 + 2.4 * dot(gd, vec2(0.6, 0.8));
		col *= clamp(lit, 0.5, 1.55);
		float rk = smoothstep(0.34, 0.56, slope + (strati(w * 0.9 + 50.0) - 0.5) * 0.3);
		if (rk > 0.01) {
			col = mix(col, roccia(w, wpos.y, vec3(0.2, 0.192, 0.21)) * clamp(lit, 0.6, 1.4), rk * 0.92);
		}
		ripido = rk;
	}

	if (materia > 0.5) {      // sotto l'erba vera il prato e' terra bruna e muschio, non grigio
		float pr = mt_vn(w * 0.42 + 9.0) * 0.65 + mt_vn(w * 1.5) * 0.35;
		col = mix(col, mix(vec3(0.098, 0.084, 0.074), vec3(0.066, 0.075, 0.052), smoothstep(0.35, 0.6, pr)) * (0.8 + 0.4 * gr), (bio == 0 ? 0.65 : bio == 6 ? 0.0 : 0.16) * (1.0 - ripido) * (1.0 - smoothstep(0.2, 0.3, col.b)));
	}
	// --- strade: selciato (villaggio, e a chiazze sulle vie principali) oppure terra battuta dai bordi sfrangiati
	vec4 road_data = texture(gmap, w * gmap_inv);
	float sd = (road_data.r - 0.5) * 8.0;
	// la pavimentazione si legge un po' spostata a caso: dove cambia, il confine e' frastagliato e non un taglio dritto
	vec2 jog = vec2(vnoise(w * 0.9 + 71.0), vnoise(w * 0.9 + 23.0)) - 0.5 + (vec2(vnoise(w * 2.7 + 7.0), vnoise(w * 2.7 + 57.0)) - 0.5) * 0.5;
	float laid = texture(gmap, (w + jog * 1.5) * gmap_inv).g;
	if (materia > 0.5 && piazza.z > 0.0) {      // attorno al falo' il selciato riempie la piazza e si perde a pietre sparse
		vec2 pd = (w - piazza.xy) * vec2(1.0, 1.15);
		float dp = length(pd) - piazza.z + (vnoise(w * 0.45 + 13.0) - 0.5) * 4.2;
		sd = min(sd, dp * 0.6);
		laid = max(laid, 1.0 - smoothstep(-0.2, 0.6, dp));
	}
	float full = smoothstep(0.72, 0.9, laid);
	float patches = smoothstep(0.1, 0.5, laid) * (1.0 - full)
		* smoothstep(0.4, 0.56, vnoise(w * 0.31 + 17.0) * 0.78 + vnoise(w * 1.15) * 0.22);
	float cob = max(full, patches);
	// il bordo del selciato e' netto; quello della terra si sfilaccia in lingue e chiazze di piu' scale
	sd += (vnoise(w * 4.5) - 0.5) * 0.26 + (vnoise(w * 12.0) - 0.5) * 0.09;
	sd += (1.0 - full) * ((vnoise(w * 0.85 + 5.0) - 0.5) * 0.55 + (vnoise(w * 2.1 + 31.0) - 0.5) * 0.34);
	float aa = max(fwidth(sd), 0.11);
	float soft = mix(0.2, 0.0, cob);
	float inside = 1.0 - smoothstep(-aa - soft, aa + soft, sd);
	float rim = max((1.0 - smoothstep(-aa, aa * 2.0, sd - 0.14)) - inside, 0.0);
	if (inside > 0.001) {
		// terra battuta: toni bruni a macchie, centro consumato piu' chiaro, sassi radi, erba che rientra dai lati
		float damp = vnoise(w * 0.55 + 41.0);
		if (sd < -1.6) {      // spiazzi larghi: li' il rumore sul reticolo fisso si vedrebbe a quadri, si usa deformato e ruotato
			mat2 giro = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
			vec2 dw = giro * w + (vec2(vnoise(w * 0.33 + 3.0), vnoise(w * 0.33 + 87.0)) - 0.5) * 5.0;
			float largo = vnoise(dw * 0.21 + 41.0) * 0.5 + vnoise(giro * dw * 0.57 + 9.0) * 0.3 + vnoise(dw * 1.6 + 23.0) * 0.2;
			damp = mix(damp, largo * 1.08, smoothstep(-1.6, -2.6, sd));
		}
		vec3 dirt = mix(vec3(0.205, 0.148, 0.098), vec3(0.275, 0.208, 0.142), vnoise(w * 1.7 + 9.0));
		dirt = mix(dirt, vec3(0.15, 0.112, 0.082), smoothstep(0.6, 0.78, damp));
		dirt *= 0.88 + 0.24 * grana(w + 7.0);
		dirt = mix(dirt, dirt * 1.16, smoothstep(-0.22, -0.62, sd) * (0.4 + 0.6 * vnoise(w * 0.9)));
		vec3 grit = stones(w + 11.3, 1.35, 0.16, 0.04, 33.0);
		dirt = mix(dirt, dirt * 0.55, grit.y);
		dirt = mix(dirt, vec3(0.22, 0.2, 0.185) * (0.75 + 0.4 * grit.z), grit.x * 0.7);
		float weeds = smoothstep(-0.5, 0.05, sd) * smoothstep(0.52, 0.72, vnoise(w * 3.3 + 3.0));
		dirt = mix(dirt, col, weeds * 0.85);
		// selciato
		vec3 paving = vec3(0.19, 0.165, 0.142) * (0.8 + 0.4 * grana(w + 13.0));
		vec3 st = stones(w + 3.7, 2.6, 0.55, 0.075, 21.0);
		paving = mix(paving, paving * 0.45, st.y);
		paving = mix(paving, vec3(0.24, 0.225, 0.23) * (0.72 + 0.5 * st.z), st.x * 0.75);
		if (materia > 0.5) {
			paving = dirt * 0.62;      // fra una pietra e l'altra c'e' la stessa terra della strada, solo piu' in ombra
		}
		col = mix(col, mix(dirt, paving, cob), inside);
	}
	col *= 1.0 - rim * mix(0.14, materia > 0.5 ? 0.14 : 0.4, cob);
	float duro = ripido * 0.8;      // sulla pietra il piede non affonda
	if (materia > 0.5 && sd < 1.4 && laid > 0.06) {
		// il selciato: pietre intere posate nella terra. Fitte in mezzo, verso il bordo ne mancano; fuori paese sono piccole e rade
		bool via = full < 0.5;
		vec2 ce;
		vec4 ci = mt_ciottoli(w, via ? 0.56 : 0.80, ce);
		vec2 la = lastrico(ce);
		float sorte = fract(ci.w * 9.7);
		float ci_sta = 1.0 - smoothstep(-0.95, 0.25, la.x);      // 1 in mezzo alla strada, 0 poco fuori
		if (via) {
			ci_sta *= smoothstep(0.1, 0.5, la.y) * smoothstep(0.38, 0.62, vnoise(ce * 0.31 + 17.0) * 0.78 + vnoise(ce * 1.15) * 0.22);
		}
		float c_e = step(sorte * 0.92 + 0.03, ci_sta);
		float fango = smoothstep(0.5, 0.72, mt_vn(w * 0.55 + 19.0) * 0.65 + mt_vn(w * 2.3) * 0.35) * (via ? 0.7 : 0.35);
		vec3 suolo = col;
		float h0 = mt_vn(w * 5.2 + 40.0);      // la faccia non e' piana: gobbe, tacche, scheggiature
		vec2 gobbe = vec2(mt_vn(w * 5.2 + vec2(40.34, 40.0)) - h0, mt_vn(w * 5.2 + vec2(40.0, 40.34)) - h0) * 2.0;
		float h1 = mt_vn(w * 13.0 + 70.0);
		gobbe += vec2(mt_vn(w * 13.0 + vec2(70.5, 70.0)) - h1, mt_vn(w * 13.0 + vec2(70.0, 70.5)) - h1) * 0.75;
		float copre = smoothstep(-0.012, 0.040, ci.x) * c_e;
		float sporca = 1.0 - smoothstep(0.0, 0.17, ci.x + (h1 - 0.5) * 0.12 + (h0 - 0.5) * 0.10);      // la terra risale sui bordi e resta nelle tacche
		vec3 pietra = mix(vec3(0.200, 0.186, 0.178), vec3(0.196, 0.164, 0.138), smoothstep(0.55, 0.95, ci.w)) * (0.74 + 0.38 * fract(ci.w * 7.3));
		pietra *= 0.66 + 0.40 * h0 + 0.28 * h1;
		pietra = mix(pietra, suolo * 1.12, clamp(sporca * 0.72 + 0.14, 0.0, 1.0));
		pietra = mix(pietra, vec3(0.20, 0.148, 0.10) * 0.7, fango * 0.8);
		float orlo = c_e * (1.0 - smoothstep(0.0, 0.07, abs(ci.x + 0.03)));      // un filo d'ombra dove la pietra entra nella terra
		pietra = mix(pietra, suolo * 0.5 + vec3(0.098, 0.086, 0.078) * 0.75, 0.55 * materia_morbida);
		col = mix(suolo * (1.0 - 0.22 * orlo), pietra, copre);
		duro = max(duro, copre * 0.88);
		mt_g = mix(mt_g, -ci.yz * (via ? 0.9 : 1.25) * (1.0 - fango * 0.5) + gobbe * (1.0 - 0.6 * sporca) + mt_g * 0.5, copre);
	}

	// --- costa e fiumi: bordo netto e irregolare come i sentieri, riva di ghiaia bagnata e filo di schiuma
	if (road_data.b > 0.004) {
		float wd = road_data.b - 0.5 + (vnoise(w * 1.3 + 61.0) - 0.5) * 0.22 + (vnoise(w * 4.5 + 13.0) - 0.5) * 0.12 + (vnoise(w * 12.0) - 0.5) * 0.05;
		float wa = max(fwidth(wd), 0.02);
		float flow = smoothstep(0.35, 0.65, road_data.a);
		float shore = smoothstep(-0.42 - wa, -0.42 + wa, wd);
		vec3 sand = mix(vec3(0.2, 0.18, 0.15), vec3(0.12, 0.11, 0.1), vnoise(w * 2.4 + 7.0));
		sand *= 0.88 + 0.24 * grana(w + 19.0);
		vec3 peb = stones(w + 5.9, 3.0, 0.4, 0.09, 47.0);
		sand = mix(sand, sand * 0.5, peb.y);
		sand = mix(sand, vec3(0.2, 0.19, 0.19) * (0.7 + 0.5 * peb.z), peb.x * 0.7);
		sand *= 1.0 - 0.35 * smoothstep(-0.18, 0.0, wd);      // bagnato vicino all'acqua
		col = mix(col, sand, shore);
		// niente seni incrociati ne' rumore sul reticolo fisso: entrambi disegnavano una scacchiera di macchie tonde.
		// Si usa rumore deformato e con ottave ruotate di angoli diversi, che spezza la griglia
		mat2 rot1 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
		mat2 rot2 = mat2(vec2(0.5, -0.866), vec2(0.866, 0.5));
		vec2 warp = vec2(vnoise(w * 0.37 + 5.0), vnoise(w * 0.37 + 41.0)) - 0.5;
		float wn = vnoise(rot1 * (w + warp * 3.0) * 0.9);
		float wv = vnoise(rot2 * (w + warp * 4.0) * 1.7 + 9.0) * 0.6 + vnoise(rot1 * (w - warp * 2.0) * 3.9 + 31.0) * 0.4;
		vec2 ws = rot1 * (w * 0.23 + warp * 2.5);
		float still = vnoise(ws) * 0.65 + vnoise(rot2 * ws * 2.3 + 11.0) * 0.35;
		vec3 sea_c = mix(vec3(0.025, 0.055, 0.08), vec3(0.05, 0.1, 0.14), smoothstep(0.2, 0.85, still));
		vec3 river_c = mix(vec3(0.06, 0.17, 0.27), vec3(0.22, 0.45, 0.58), smoothstep(0.35, 0.85, wn * 0.45 + wv * 0.55));
		vec3 water = mix(sea_c, river_c, flow);
		if (materia > 0.5) {
			// acqua vera (2 gen): a riva si vede il fondo, al largo e' nera; sopra solo creste sottili e spezzate che corrono con la
			// corrente (i fiumi scendono da nord a sud). Le chiazze larghe e lente, con la superficie piegata, parevano mercurio
			float fondo = smoothstep(0.0, 0.42, wd);
			vec2 cor = w + warp * 2.0;
			vec2 giu = vec2(w.x + (warp.x + warp.y) * 1.2, w.y);
			float o1 = mix(mt_vn(rot1 * cor * vec2(1.6, 3.4) + vec2(TIME * 0.16, TIME * 0.34)), mt_vn(giu * vec2(3.0, 0.75) - vec2(0.0, TIME * 1.15)), flow);
			float o2 = mix(mt_vn(rot2 * cor * vec2(2.6, 5.2) - vec2(TIME * 0.30, TIME * 0.22)), mt_vn(giu * vec2(5.2, 1.5) + vec2(7.0, -TIME * 1.75)), flow);
			float onda = o1 * 0.62 + o2 * 0.38;
			float cresta = smoothstep(0.045, 0.012, abs(o1 - 0.52)) * smoothstep(0.46, 0.60, o2);
			vec3 basso = bio == 3 ? vec3(0.050, 0.060, 0.040) : vec3(0.064, 0.066, 0.058);
			vec3 largo = mix(bio == 3 ? vec3(0.016, 0.036, 0.033) : vec3(0.022, 0.042, 0.058), vec3(0.046, 0.092, 0.118), flow);
			largo *= 0.62;
			basso = mix(basso, sand * vec3(0.44, 0.50, 0.48), 0.75);      // i sassi del fondo
			water = mix(basso, largo, fondo);
			water *= 0.86 + 0.28 * smoothstep(0.35, 0.65, onda);
			water += vec3(0.085, 0.112, 0.120) * cresta * (0.45 + 0.55 * flow) * (0.35 + 0.65 * fondo);
			water *= 0.90 + 0.20 * still;
			if (bio == 3) {      // lenticchia d'acqua a chiazze, piu' fitta verso la riva
				float len = smoothstep(0.56, 0.64, mt_vn(w * 0.55 + 21.0) * 0.6 + mt_vn(w * 2.3 + onda * 0.2) * 0.4 - fondo * 0.10);
				water = mix(water, vec3(0.038, 0.062, 0.030) * (0.7 + 0.6 * mt_vn(w * 9.0)), len * 0.70);
			}
			acqua_g = vec2(o1 - 0.5, o2 - 0.5) * smoothstep(-0.02, 0.12, wd);
			vec2 ed = w - map_off - w3d_player.xz;      // cerchi dove l'eroe tocca la riva
			float el = length(ed);
			float cerchio = sin(el * 9.0 - TIME * 5.0) * smoothstep(3.2, 0.6, el);
			acqua_g += ed / max(el, 0.05) * cerchio * 0.55;
			water *= 1.0 + 0.30 * cerchio;
			if (materia_bagnato > 0.05) {      // la pioggia: un cerchio per casella, ognuno a tempo suo
				vec2 pg = floor(w * 1.7);
				vec2 pf = fract(w * 1.7) - 0.5 - (vec2(hsh(pg), hsh(pg + 7.0)) - 0.5) * 0.5;
				float pt = fract(TIME * 0.9 + hsh(pg + 3.0));
				float pl = length(pf);
				float an = smoothstep(0.07, 0.0, abs(pl - pt * 0.42)) * (1.0 - pt) * materia_bagnato;
				acqua_g += pf / max(pl, 0.02) * an * 0.6;
				water += vec3(0.05, 0.065, 0.072) * an;
			}
		}
		float foam = (1.0 - smoothstep(0.07 - wa, 0.07 + wa, wd)) * step(0.35, vnoise(w * 3.7 + 23.0));
		water = mix(water, materia > 0.5 ? vec3(0.085, 0.108, 0.108) : vec3(0.3, 0.42, 0.48), foam * (materia > 0.5 ? 0.80 * step(0.55, vnoise(w * 5.1 + TIME * 0.12)) : mix(0.55, 0.85, flow)));
		col = mix(col, water, smoothstep(-wa, wa, wd));
	}

	// --- neve che si posa: chiazze dal bordo netto che si allargano; meno sui sentieri battuti, niente in acqua
	if (neve > 0.01) {
		float sn = vnoise(w * 0.35 + 83.0) * 0.55 + vnoise(w * 1.3 + 37.0) * 0.3 + vnoise(w * 4.6) * 0.15;
		sn -= inside * 0.12 + ripido * 0.16;      // sulla roccia ripida la neve tiene solo a chiazze
		float th = 0.9 - 0.36 * neve;
		float sa = max(fwidth(sn), 0.02);
		float lay = smoothstep(th - sa, th + sa, sn);
		float dust = smoothstep(th - 0.12, th, sn) * smoothstep(0.5, 0.66, grana(w * 1.3 + 5.0));     // spolverata attorno
		float dry = 1.0 - smoothstep(0.4, 0.5, road_data.b);
		vec3 snow_c = vec3(0.34, 0.39, 0.5) * (0.92 + 0.16 * grana(w)) * (0.9 + 0.1 * smoothstep(th, th + 0.1, sn));
		col = mix(col, snow_c, max(lay, dust * 0.7) * dry * min(neve * 4.0, 1.0) * 0.82);
	}

	if (materia > 0.5) {      // I SEGNI: stessa grana, stessi pixel e stessa tinta del suolo che hanno sotto
		float vic = smoothstep(tracce_lato * 0.48, tracce_lato * 0.42, max(abs(wpos.x - w3d_player.x), abs(wpos.z - w3d_player.z)));
		vec2 tw = w + (vec2(mt_vn(w * 7.0), mt_vn(w * 7.0 + 19.0)) - 0.5) * 0.11;      // l'orlo si sbriciola come la terra
		vec4 tr = texture(tracce, tw / tracce_lato) * vic * (1.0 - smoothstep(0.46, 0.52, road_data.b));
		if (tr.r + tr.g + tr.a > 0.01) {
			float chiaro = smoothstep(0.20, 0.32, col.b);      // la neve
			float molle = (1.0 - duro) * mix(0.75, 1.25, chiaro);
			float giu = smoothstep(0.18, 0.72, tr.r + (gr - 0.5) * 0.30) * molle;
			vec2 pend = vec2(texture(tracce, (tw + vec2(0.083, 0.0)) / tracce_lato).r, texture(tracce, (tw + vec2(0.0, 0.083)) / tracce_lato).r) - tr.r;
			mt_g -= pend * molle * vic * 2.2;      // l'orma e' una conca: la luce la modella
			col *= (1.0 - 0.58 * giu) * (1.0 + 0.30 * molle * smoothstep(0.02, 0.10, tr.r) * (1.0 - smoothstep(0.10, 0.30, tr.r)));      // affondata e scura, con la terra spinta fuori sull'orlo
			col = mix(col, vec3(0.20, 0.24, 0.33) * (0.85 + 0.3 * gr), 0.35 * giu * chiaro);
			float sg = smoothstep(0.30, 0.66, tr.g + (gr - 0.5) * 0.40 + (mt_vn(w * 3.3) - 0.5) * 0.25);
			col = mix(col, col * vec3(0.50, 0.13, 0.12) + vec3(0.056, 0.004, 0.004), sg * 0.90);      // assorbito: sotto si legge ancora la terra
			float br = smoothstep(0.10, 0.85, tr.a + (gr - 0.5) * 0.25 + (mt_vn(w * 1.9) - 0.5) * 0.45);
			col = mix(col, vec3(0.040, 0.034, 0.032) + col * 0.10, br * 0.94);
			col += vec3(0.060, 0.056, 0.054) * br * br * smoothstep(0.55, 0.85, mt_vn(w * 4.1 + 3.0));      // la cenere, a spruzzi
		}
	}
	{
		float ll = dot(col, vec3(0.3, 0.59, 0.11));
		col = mix(vec3(ll), col, sat_k) * boost;
	}
	if (cel_shading > 0.5) {
		// cell shading: la chiarezza del suolo a gradini netti (prima di luci ed effetti), colori piu' pieni
		float cl = max(dot(col, vec3(0.3, 0.59, 0.11)), 0.004);
		col *= exp2(floor(log2(cl) * 1.6 + 0.5) / 1.6) / cl;      // gradini a passo costante in "stop": il suolo scuro non si schiarisce
		col = mix(vec3(dot(col, vec3(0.3, 0.59, 0.11))), col, 1.15);
	}
	float pozza = 0.0;
	vec2 pozza_g = vec2(0.0);
	if (materia > 0.5 && materia_pozze > 0.02) {      // le pozzanghere: negli avvallamenti delle strade e della terra battuta, crescono piovendo e si asciugano piano
		float buca = mt_vn(w * vec2(0.52, 0.60) + 40.0) * 0.64 + mt_vn(w * 1.35 + 11.0) * 0.27 + mt_vn(w * 4.0) * 0.09;
		float dove = smoothstep(0.35, -0.55, (road_data.r - 0.5) * 8.0);      // quasi tutte sulle strade
		float soglia = mix(0.88, 0.715, dove) - 0.120 * materia_pozze;
		float asciutto = smoothstep(0.48, 0.40, road_data.b) * smoothstep(0.93, 0.97, wn.y) * (bio == 5 || bio == 6 ? 0.0 : 1.0);      // niente sulla neve, sulla lava, in pendio
		pozza = smoothstep(soglia, soglia + 0.022, buca) * asciutto;
		float orlo = smoothstep(soglia - 0.050, soglia, buca) * asciutto;
		col *= 1.0 - 0.28 * orlo;      // il fango attorno
		if (pozza > 0.0) {
			float anello = 0.0;
			if (materia_bagnato > 0.05) {
				vec2 pg = floor(w * 2.3);
				vec2 pf = fract(w * 2.3) - 0.5 - (vec2(hsh(pg), hsh(pg + 7.0)) - 0.5) * 0.5;
				float pt = fract(TIME * 0.9 + hsh(pg + 3.0));
				float pl = length(pf);
				anello = smoothstep(0.08, 0.0, abs(pl - pt * 0.40)) * (1.0 - pt) * materia_bagnato;
				pozza_g = pf / max(pl, 0.02) * anello * 0.5;
			}
			float vela = mt_vn(w * vec2(0.8, 1.7) + vec2(TIME * 0.05, 0.0));      // il cielo coperto, appena
			col = mix(col, col * 0.16 + vec3(0.011, 0.014, 0.017) * (0.5 + 1.1 * vela) + vec3(0.020, 0.026, 0.029) * anello, pozza * 0.88);
		}
	}
	vec3 add = vec3(0.0);
	for (int i = 0; i < 16; i++) {
		vec4 L = lamps[i];
		if (L.w > 0.0) {
			vec3 dd = L.xyz - wpos;
			float len = max(length(dd), 0.01);
			float a = L.w * smoothstep(12.0, 1.5, len);
			a *= a;
			float nl = max(dot(wn, dd / len), 0.0) * 0.6 + 0.4;
			vec3 lc = dot(lamp_col[i], vec3(1.0)) > 0.01 ? lamp_col[i] : vec3(0.90, 0.76, 0.64);
			add += lc * a * nl;
		}
	}
	float dist = length(wpos.xz - w3d_player.xz);
	float hg = 1.0 - smoothstep(0.0, 21.0, dist);
	hg = hg * (0.45 + 0.55 * hg);
	if (materia > 0.5) {
		add *= 0.60;      // grafica nuova: la luce la fanno i fuochi veri; di quella finta resta il riverbero
		hg *= 0.55 + 0.35 * materia_morbida;
	}
	add += vec3(0.90, 0.83, 0.74) * hero_glow * hg * (0.6 + 0.4 * max(wn.y, 0.0)) * 2.3;
	float lum = 1.0 - smoothstep(fade_a * 0.45, fade_b, dist);
	float floor_l = floor_min + (1.0 - floor_min) * lum;
	ALBEDO = col * floor_l * mix(1.0, lum, 0.55);
	ROUGHNESS = 1.0;
	if (materia > 0.5) {
		float acqua = smoothstep(0.48, 0.52, road_data.b);
		float bagna = materia_bagnato * (0.5 + 0.5 * mt_vn(w * 0.5));
		ALBEDO *= 1.0 - 0.35 * bagna * (1.0 - acqua);
		ROUGHNESS = mix(mix(mt_r, 0.3, bagna * 0.8), 0.22, acqua);
		mt_g *= 1.0 - 0.8 * materia_morbida;
		mt_g = mix(mt_g, acqua_g * 0.30, acqua);
		mt_g = mix(mt_g, pozza_g, pozza);
		ROUGHNESS = mix(ROUGHNESS, 0.62, pozza);      // mai uno specchio: il fuoco ci lascia solo un velo
		acqua_v = max(acqua, pozza * 0.5);
		fn = normalize(mix(fn, mat3(VIEW_MATRIX) * vec3(0.0, 1.0, 0.0), max(acqua, pozza)));      // lo specchio d'acqua e' piano: non si vedono i triangoli del fondo
		NORMAL = normalize(fn - mat3(VIEW_MATRIX) * vec3(mt_g.x, 0.0, mt_g.y));
	}
	EMISSION = col * add * 0.62 * lum + col * 0.045 * (1.0 - smoothstep(fade_a * 0.5, fade_b, dist));
	if (lava > 0.0) {      // la lava fa luce da se', e respira piano
		EMISSION += vec3(0.27, 0.062, 0.009) * lava * (1.0 - inside) * lum * (0.75 + 0.25 * sin(TIME * 0.9 + mt_vn(w * 0.3) * 9.0));
	}
}


// come il calcolo standard del motore; con la materia si aggiunge un velo di riflesso solo quando piove
void light() {
	vec3 vicina = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
	if (materia > 0.5) {      // vicino alla fiamma la luce satura invece di bruciare i colori
		vicina /= 1.0 + 0.22 * max(vicina.r, vicina.g);
		vicina *= 1.0 - 0.62 * smoothstep(0.10, 0.22, dot(ALBEDO, vec3(0.333)));      // sulla neve il fuoco si allarga ma non la tinge d'arancio
	}
	DIFFUSE_LIGHT += vicina;
	if (materia > 0.5) {
		SPECULAR_LIGHT += max(materia_bagnato, acqua_v * 0.22) * mt_riflesso(NORMAL, LIGHT, VIEW, ROUGHNESS) * ATTENUATION * LIGHT_COLOR;
	}
}
