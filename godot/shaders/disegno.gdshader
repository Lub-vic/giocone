shader_type spatial;
// Personaggi "disegnati male": colore piatto in due toni che bolle a scatti. Lo stile vale per tutti ed e' globale
// (disegno_stile in Impostazioni progetto > Shader Globals): 0 = A pennarello, 1 = C pastello a cera (tratteggio),
// 2 = A+C (pennarello, cera solo nelle ombre). Il contorno e' in disegno_linea (disegno_contorno: 0 = spento).
// Nel mondo (mondo = 1, lo mette W3D) prendono la stessa luce delle case: fuochi e lanterne simulati (lamps), l'alone
// dell'eroe, il buio che cresce lontano, le luci vere con le ombre e la nebbia. Fuori dal mondo (laboratorio, ritratti)
// sono a colori pieni.
render_mode cull_disabled, specular_disabled, diffuse_lambert;

global uniform float disegno_stile;
global uniform float disegno_contorno;      // senza contorno il colore non esce dai bordi
global uniform vec3 w3d_player;
global uniform float disegno_contrasto;     // 1 = l'ombra con il suo colore pieno; meno = luce e ombra piu' vicine
global uniform float disegno_saturazione;   // 1 = i colori della tavolozza; meno = piu' spenti, vicini allo scenario

uniform vec4 col : source_color = vec4(1.0);          // parte in luce
uniform vec4 col_s : source_color = vec4(0.4);        // parte in ombra
uniform bool luce = false;                            // occhi e cose accese: pieni, senza ombra ne tratteggio
uniform float boil = 0.012;                           // quanto tremano i vertici
uniform float fps = 7.0;                              // scatti al secondo del tremolio
uniform vec2 fuori_bordo = vec2(4.0, -3.0);           // di quanti pixel il colore esce dal contorno (A e A+C)

// la luce del mondo (copiata dal materiale dei personaggi del mondo, w3d.gdshader)
uniform float mondo = 0.0;
uniform float luce_k = 1.6;                           // quanto sono chiari rispetto alle case (le tinte sono scure)
uniform float floor_min = 0.62;
uniform float fade_a = 54.0;
uniform float fade_b = 72.0;
uniform float hero_glow = 1.0;
uniform float lamp_cap = 0.0;
uniform vec4 lamps[16];
uniform vec3 lamp_col[16];

// chiaroscuro da cinema (solo nelle cutscene che lo accendono): luce dura da un lato e un filo colorato dall'altro
uniform float dramma = 0.0;
uniform vec3 chiave = vec3(1.0, 0.3, 0.3);             // verso la luce, nel mondo
uniform vec3 filo = vec3(0.0);                         // colore del controluce

vec3 h3(vec3 p) { p = fract(p * vec3(.1031, .1030, .0973)); p += dot(p, p.yxz + 33.33); return fract((p.xxy + p.yxx) * p.zyx); }
float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }

varying vec3 wpos;

void vertex() {
	float fr = floor(TIME * fps);
	VERTEX += (h3(VERTEX * 9.0 + fr * 3.1) - 0.5) * boil;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float st = round(disegno_stile);
	if (st != 1.0 && !luce && disegno_contorno > 0.5) {
		// il colore esce dal contorno: lo spostamento in pixel si fa sui vertici veri (non su POSITION, che
		// impedirebbe alla figura di fare ombra)
		vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
		float w = max(-v.z, 0.05);
		float px = w * 2.0 / (VIEWPORT_SIZE.y * abs(PROJECTION_MATRIX[1][1]));
		float sc = -v.z > 0.05 ? clamp(0.0054 / px, 0.0, 3.0) : 0.0;
		v.xy += fuori_bordo * vec2(1.0, -1.0) * sc * px;
		VERTEX = (inverse(MODELVIEW_MATRIX) * v).xyz;
	}
}

void fragment() {
	float st = round(disegno_stile);
	float k = max(VIEWPORT_SIZE.y / 440.0, 0.5);
	float fr = floor(TIME * fps);
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(n, VIEW) < 0.0) n = -n;
	NORMAL = n;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float l = dot(wn, normalize(vec3(-0.5, 0.75, 0.45)));
	float lit = step(0.2 + (vn(FRAGCOORD.xy * 0.03 / k + fr) - 0.5) * 0.3, l);
	vec3 base = mix(mix(col.rgb, col_s.rgb, disegno_contrasto), col.rgb, lit);
	base = mix(vec3(dot(base, vec3(0.3, 0.59, 0.11))), base, disegno_saturazione);
	if (luce) {
		base = col.rgb * 1.6;
	} else if (st >= 1.0) {
		float ang = 0.7 + h1(vec2(fr, 1.0)) * 0.6;
		vec2 fc = FRAGCOORD.xy / k;
		float s = (fc.x * cos(ang) + fc.y * sin(ang)) / 5.0 + vn(fc * 0.04 + fr) * 1.5;
		float stroke = smoothstep(0.2, 0.55, fract(s)) * smoothstep(1.0, 0.75, fract(s));
		float cover = mix(0.35, st == 2.0 ? 1.2 : 0.8, lit) + vn(fc * 0.02 - fr) * 0.3;
		base = mix(col_s.rgb * 0.35, base, step(1.0 - cover, stroke));
		float grain = st == 2.0 ? 0.1 : 0.15;
		base *= 1.0 - grain + grain * 2.0 * vn(FRAGCOORD.xy * 0.7 / k);
	}
	ROUGHNESS = 1.0;
	if (dramma > 0.0 && !luce) {
		vec3 k_dir = normalize(chiave);
		float c = smoothstep(-0.45, 0.7, dot(wn, k_dir));
		float contro = smoothstep(0.35, 0.75, dot(wn, normalize(vec3(-k_dir.x, 0.25, -k_dir.z))));
		ALBEDO = vec3(0.0);
		EMISSION = mix(col_s.rgb * 0.55, col.rgb * vec3(1.0, 0.93, 0.82) * dramma, c) + filo * contro * 0.12;
	} else if (mondo < 0.5 || luce) {
		// a colori pieni: nessuna luce li cambia
		ALBEDO = vec3(0.0);
		EMISSION = base;
	} else {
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
		add += vec3(0.90, 0.83, 0.74) * hero_glow * hg * (0.6 + 0.4 * max(wn.y, 0.0)) * 2.3;
		if (lamp_cap > 0.0) {
			float forte = max(add.r, max(add.g, add.b));
			if (forte > 0.001) {
				add *= lamp_cap * (1.0 - exp(-forte / lamp_cap)) / forte;
			}
		}
		float lum = 1.0 - smoothstep(fade_a * 0.45, fade_b, dist);
		float floor_l = floor_min + (1.0 - floor_min) * lum;
		vec3 c2 = base * luce_k;
		ALBEDO = c2 * floor_l * mix(1.0, lum, 0.55);
		EMISSION = c2 * add * 0.62 * lum + c2 * 0.045 * (1.0 - smoothstep(fade_a * 0.5, fade_b, dist));
	}
}

// le luci vere (il falo' e le fiamme piu' vicine), con lo stesso tetto del mondo
void light() {
	vec3 arriva = DIFFUSE_LIGHT + clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
	if (lamp_cap > 0.0) {
		float forte = max(arriva.r, max(arriva.g, arriva.b));
		if (forte > lamp_cap) {
			arriva *= lamp_cap / forte;
		}
	}
	DIFFUSE_LIGHT = arriva;
}
