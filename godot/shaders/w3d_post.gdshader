shader_type canvas_item;
// Passaggio finale: niente retinatura. Contorni scuri, nessun riverbero (bordi netti), tono freddo nelle ombre e caldo nelle luci.
uniform float outline = 0.32;
// nelle scene notturne (rituale, campanile) gli scarti di luce sono piccoli e la soglia fissa non scatta quasi mai:
// con "notte" lo scarto si misura rispetto a quanto e' chiaro il punto, e le linee compaiono anche al buio
uniform float notte = 0.0;
uniform float notte_forza = 0.66;
uniform vec2 px = vec2(480.0, 270.0);
uniform float glitch = 0.0;
// quanto il glitch sposta l'immagine (strappi laterali): 0 = restano solo colori separati e righe
uniform float scatti = 1.0;
uniform float fisheye = 0.0;
// cutscene dell'ufo: lente della bolla temporale, onda d'urto, cielo in tempesta, lampi e tempo fermo
uniform vec2 warp_c = vec2(0.5);
uniform float warp_r = 0.0;
uniform float warp_k = 0.0;
uniform float wave_r = 0.0;
uniform float wave_k = 0.0;
uniform float storm = 0.0;
uniform float lit = 0.0;
uniform float mono = 0.0;
// la "fotografia" di una scena (oggi la scalata): contrasto attorno a un grigio scuro ed esposizione. 1.0 = com'e'
uniform float foto_contrasto = 1.0;
uniform float foto_luce = 1.0;
uniform float foto_perno = 0.24;
// stile alternativo del duello: dove la maschera segna il custode l'immagine resta nitida, altrove si torna alla
// griglia solita (i punti a 960x540), cosi' il resto non cambia
uniform float custode = 0.0;
uniform sampler2D custode_mask : filter_linear, repeat_disable;
// pennellata (menu debug): 0 spenta, 1 morbido, 2 gouache. Le facce dei poligoni si fondono in zone di colore e la luce va a pochi livelli; luci ed effetti (punti molto chiari) restano com'erano
uniform int pennellata = 0;

float luma(vec3 c) {
	return dot(c, vec3(0.3, 0.59, 0.11));
}
float hsh(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

vec3 pennello(sampler2D tx, vec2 uv, vec2 o, int r) {
	vec3 best = vec3(0.0);
	float bv = 1e9;
	for (int q = 0; q < 4; q++) {
		vec3 s = vec3(0.0);
		float sl = 0.0;
		float sl2 = 0.0;
		float n = 0.0;
		for (int i = 0; i < 5; i++) {
			for (int j = 0; j < 5; j++) {
				if (i > r || j > r) continue;
				vec2 d = vec2((q % 2 == 1) ? float(i) : -float(i), (q / 2 == 1) ? float(j) : -float(j));
				vec3 c = texture(tx, uv + o * d).rgb;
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

// luce a pochi livelli senza cambiare la tinta
vec3 livelli(vec3 c, float n, float lift) {
	float l = max(luma(c), 0.02);
	float l2 = mix(l, clamp(pow(l, 0.55) * 1.25, 0.0, 1.0), lift);
	float q = floor(l2 * n + 0.5) / n;
	return clamp(clamp(c / l, 0.0, 1.8) * q, 0.0, 1.0);
}

void fragment() {
	vec2 uv = UV;
	vec2 fish_q = uv - 0.5;
	uv = 0.5 + fish_q * (1.0 + fisheye * dot(fish_q, fish_q) * 2.0);
	vec2 o = 1.0 / px;
	float nitido = custode > 0.5 ? step(0.5, texture(custode_mask, UV).a) : 0.0;
	if (custode > 0.5 && nitido < 0.5) {
		uv = (floor(uv * px) + 0.5) / px - vec2(0.25) / px;
	}
	float split = 0.0;
	if (warp_k > 0.001 && warp_r > 0.001) {
		// la bolla piega lo spazio: l'immagine si torce e si gonfia lungo il bordo
		vec2 dv = (uv - warp_c) * vec2(px.x / px.y, 1.0);
		float len = max(length(dv), 0.0001);
		float rim = exp(-pow((len - warp_r * 1.04) / (warp_r * 0.2 + 0.012), 2.0));
		float tw = rim * 0.09 * warp_k * sin(TIME * 3.0 + len * 24.0);
		vec2 nv = vec2(dv.x * cos(tw) - dv.y * sin(tw), dv.x * sin(tw) + dv.y * cos(tw));
		nv -= dv / len * rim * min(warp_r, 0.35) * 0.11 * warp_k;
		uv = warp_c + nv / vec2(px.x / px.y, 1.0);
		split += rim * warp_k * 2.6;
	}
	if (wave_k > 0.001) {
		vec2 dw = (uv - warp_c) * vec2(px.x / px.y, 1.0);
		float lw = max(length(dw), 0.0001);
		float ring = exp(-pow((lw - wave_r) / 0.07, 2.0));
		uv -= dw / lw * ring * 0.045 * wave_k / vec2(px.x / px.y, 1.0);
		split += ring * wave_k * 4.0;
	}
	// intrusioni del futuro: bande che slittano e colori che si separano, a scatti
	float tk = floor(TIME * 7.0);
	float band = step(0.95 - glitch * 0.09, fract(sin(floor(uv.y * 48.0) * 12.9898 + tk * 78.233) * 43758.5453));
	uv.x += scatti * band * glitch * 0.08 * (fract(sin(tk * 91.7 + floor(uv.y * 48.0)) * 437.58) - 0.5);
	// blocchi larghi che si strappano di lato
	float blk = step(0.92 - glitch * 0.14, fract(sin(floor(uv.y * 11.0) * 41.3 + tk * 17.9) * 9371.7));
	uv.x += scatti * blk * glitch * 0.1 * (fract(sin(tk * 5.7 + floor(uv.y * 11.0) * 3.1) * 733.1) - 0.5);
	uv.x += (fract(sin(tk * 33.1) * 4375.8) - 0.5) * 0.012 * glitch * scatti;
	vec3 c = texture(TEXTURE, uv).rgb;
	if (pennellata == 5) {
		// miniatura ad acquerello: campiture morbide con il pigmento che si raccoglie ai bordi, nessun nero pieno (si schiarisce verso la carta), grana della carta
		vec3 bs = c;
		for (int k5 = 0; k5 < 8; k5++) {
			float a5 = float(k5) * 0.785398;
			bs += texture(TEXTURE, uv + vec2(cos(a5), sin(a5)) * o * 1.8).rgb;
		}
		vec3 w5 = mix(c, bs / 9.0, 0.9);
		w5 = mix(w5, pennello(TEXTURE, uv, o, 2), 0.35);
		w5 *= 1.7;
		w5 = w5 / (1.0 + 0.3 * w5);
		float lw5 = luma(w5);
		w5 = mix(vec3(lw5), w5, 1.5);
		// pigmento ai bordi: dove la luce cambia in fretta si scurisce un poco
		float g5 = abs(luma(texture(TEXTURE, uv + vec2(o.x * 2.0, 0.0)).rgb) - luma(texture(TEXTURE, uv - vec2(o.x * 2.0, 0.0)).rgb))
				+ abs(luma(texture(TEXTURE, uv + vec2(0.0, o.y * 2.0)).rgb) - luma(texture(TEXTURE, uv - vec2(0.0, o.y * 2.0)).rgb));
		w5 *= 1.0 - clamp(g5 * 1.6, 0.0, 0.28);
		// l'acquerello non ha neri: le ombre si alzano verso un blu-viola chiaro
		w5 = mix(w5, vec3(0.20, 0.21, 0.30), 0.12 * (1.0 - smoothstep(0.0, 0.4, luma(w5))));
		w5 = (w5 - 0.3) * 1.4 + 0.32;
		// carta: macchie larghe e grana fine
		vec2 pg = floor(uv * px * 0.5);
		float carta = 0.97 + 0.03 * hsh(floor(uv * px * 0.12) + 3.7);
		w5 = mix(vec3(0.96, 0.94, 0.88), w5, 0.97) * carta;
		vec2 q5 = uv - 0.5;
		w5 *= max(1.0 - 0.55 * dot(q5, q5), 0.0);
		c = clamp(w5, 0.0, 1.0);
	} else if (pennellata == 4) {
		// notte gotica: buio sporco, colori quasi spenti, ombre verde-blu e luci calde, foschia e grana uguali su tutto
		vec3 orig = c;
		vec3 c0 = mix(orig, pennello(TEXTURE, uv, o, 1), 0.45);
		vec3 bl = vec3(0.0);
		vec3 bl2 = vec3(0.0);
		for (int k = 0; k < 8; k++) {
			float a = float(k) * 0.785398;
			vec2 dir = vec2(cos(a), sin(a));
			bl += texture(TEXTURE, uv + dir * o * 3.0).rgb;
			bl2 += texture(TEXTURE, uv + dir * o * 9.0).rgb;
		}
		bl /= 8.0;
		bl2 /= 8.0;
		// colori veri (blu notte, legno, verde, fuoco), ma molto piu' bui: niente tinte aggiunte
		c = mix(c0, bl, 0.05);
		c = mix(vec3(luma(c)), c, 0.85);
		c *= 0.62;
		c = (c * (2.51 * c + 0.03)) / (c * (2.43 * c + 0.59) + 0.14);
		c = pow(max(c, vec3(0.0)), vec3(1.3));
		c = c * 0.95 + vec3(0.010, 0.011, 0.014);
		c = min(c * 1.6, vec3(1.0));
		float fuoco = smoothstep(0.22, 0.45, clamp(orig.r - orig.b, 0.0, 1.0)) * smoothstep(0.5, 0.8, luma(orig));
		c = mix(c, orig, fuoco);
		c += bl2 * smoothstep(0.78, 0.97, luma(bl2)) * 0.12;
		c *= 0.97 + 0.06 * hsh(floor(uv * px * 0.5) + floor(TIME * 8.0));
		vec2 qg = uv - 0.5;
		c *= max(1.0 - 1.3 * dot(qg, qg), 0.0);
	} else if (pennellata > 0) {
		vec3 orig = c;
		c = pennello(TEXTURE, uv, o, pennellata == 1 ? 2 : 3);
		c = livelli(c, pennellata == 1 ? 6.0 : 5.0, 0.0);
		// toni molto scuri: curva che schiaccia le ombre, niente schiarita
		c = pow(c, vec3(1.3)) * 0.82;
		if (pennellata == 2) {
			c = mix(vec3(luma(c)), c, 0.7) * 0.94 + vec3(0.10, 0.09, 0.12) * 0.06;
		}
		if (pennellata == 3) {
			// denso: pennellata larga + sfumatura dei bordi + una sola tavolozza fredda per tutto + grana di tela + vignettatura
			vec3 c0 = pennello(TEXTURE, uv, o, 4);
			vec3 bl = vec3(0.0);
			for (int k = 0; k < 8; k++) {
				float a = float(k) * 0.785398;
				bl += texture(TEXTURE, uv + vec2(cos(a), sin(a)) * o * 3.0).rgb;
			}
			c = mix(c0, bl / 8.0, 0.35);
			float lv = pow(max(luma(c), 0.0), 0.85);
			vec3 r0 = vec3(0.015, 0.016, 0.03);
			vec3 r1 = vec3(0.07, 0.075, 0.12);
			vec3 r2 = vec3(0.19, 0.20, 0.27);
			vec3 r3 = vec3(0.46, 0.47, 0.53);
			vec3 mp = lv < 0.33 ? mix(r0, r1, lv / 0.33) : (lv < 0.66 ? mix(r1, r2, (lv - 0.33) / 0.33) : mix(r2, r3, (lv - 0.66) / 0.34));
			vec3 tint = clamp(c / max(luma(c), 0.02), 0.6, 1.5);
			c = mix(c * 0.8, mp * tint, 0.65);
			c = livelli(c, 8.0, 0.0);
			vec2 g = floor(uv * px);
			c *= 0.92 + 0.16 * hsh(g) + 0.04 * sin((uv.x + uv.y) * px.x * 0.9);
			vec2 q = uv - 0.5;
			c *= 1.0 - 0.9 * dot(q, q);
		}
		c = mix(c, orig, smoothstep(0.84, 0.96, luma(orig)));
	}
	if (nitido > 0.5) {
		// i suoi bordi si ammorbidiscono qui, solo su di lui: media coi punti accanto (a piena risoluzione)
		vec2 q1 = vec2(1.0 / 1920.0, 1.0 / 1080.0);
		vec3 near4 = texture(TEXTURE, uv + vec2(q1.x, 0.0)).rgb + texture(TEXTURE, uv - vec2(q1.x, 0.0)).rgb
				+ texture(TEXTURE, uv + vec2(0.0, q1.y)).rgb + texture(TEXTURE, uv - vec2(0.0, q1.y)).rgb;
		c = mix(c, near4 * 0.25, smoothstep(0.04, 0.2, distance(c, near4 * 0.25)) * 0.65);
	}
	if (glitch > 0.001) {
		// aberrazione cromatica marcata: i tre canali si separano in orizzontale e un po' in verticale
		float ca = glitch * 5.0;
		c.r = texture(TEXTURE, uv + vec2(o.x * ca, -o.y * ca * 0.3)).r;
		c.g = texture(TEXTURE, uv + vec2(0.0, o.y * ca * 0.5)).g;
		c.b = texture(TEXTURE, uv - vec2(o.x * ca * 1.2, 0.0)).b;
		c = mix(c, c * vec3(0.82, 1.04, 1.18), clamp(glitch, 0.0, 1.0) * 0.35);
		c += vec3(0.5, 0.0, 0.6) * band * glitch * 0.35;
		c += glitch * 0.06 * step(0.985, fract(sin(floor(uv.y * 270.0) * 7.77 + tk * 13.1) * 311.7));
	}
	if (split > 0.05) {
		vec2 sd = normalize(uv - warp_c + vec2(0.0001)) * o * split;
		c.r = texture(TEXTURE, uv + sd).r;
		c.b = texture(TEXTURE, uv - sd).b;
	}
	float l = luma(c);
	float e = 0.0;
	e = max(e, abs(l - luma(texture(TEXTURE, uv + vec2(o.x, 0.0)).rgb)));
	e = max(e, abs(l - luma(texture(TEXTURE, uv - vec2(o.x, 0.0)).rgb)));
	e = max(e, abs(l - luma(texture(TEXTURE, uv + vec2(0.0, o.y)).rgb)));
	e = max(e, abs(l - luma(texture(TEXTURE, uv - vec2(0.0, o.y)).rgb)));
	float linea = smoothstep(0.13, 0.32, e) * outline;
	if (notte > 0.0) {
		// un profilo vero continua: il salto deve esserci sia al punto accanto sia a quello dopo. Cosi' i segni
		// dipinti sulle pietre (un punto o due) non diventano puntini neri
		float profilo = 0.0;
		float chiaro = l;
		vec2 versi[4] = {vec2(1.0, 0.0), vec2(-1.0, 0.0), vec2(0.0, 1.0), vec2(0.0, -1.0)};
		for (int i = 0; i < 4; i++) {
			float vicino = luma(texture(TEXTURE, uv + versi[i] * o).rgb);
			float oltre = luma(texture(TEXTURE, uv + versi[i] * o * 3.0).rgb);
			float stesso = step(0.0, (l - vicino) * (l - oltre));
			profilo = max(profilo, min(abs(l - vicino), abs(l - oltre)) * stesso);
			chiaro = max(chiaro, max(vicino, oltre));
		}
		linea = mix(linea, max(linea, smoothstep(0.13, 0.34, profilo / (chiaro + 0.09)) * notte_forza), notte);
	}
	c *= 1.0 - linea * (1.0 - nitido);
	float ll = luma(c);
	c = mix(vec3(ll), c, 0.85);
	c *= mix(vec3(0.88, 0.94, 1.12), vec3(1.03, 0.99, 0.95), smoothstep(0.08, 0.5, ll));
	if (foto_contrasto != 1.0 || foto_luce != 1.0) {
		// si lavora sulla chiarezza, non sui canali: le ombre scendono senza diventare un nero piatto e i colori restano
		float fl = max(luma(c), 0.002);
		c *= clamp(pow(fl / foto_perno, foto_contrasto - 1.0), 0.0, 1.45) * foto_luce;
	}
	vec2 q = uv - 0.5;
	c *= 1.0 - smoothstep(0.28, 0.82, length(q * vec2(1.0, 0.9))) * 0.75;
	if (storm > 0.001) {
		// la luce se ne va: ombre blu violette, le fonti di energia restano accese
		float sl = luma(c);
		vec3 night = c * vec3(0.62, 0.68, 1.08);
		c = mix(c, mix(night, c, smoothstep(0.35, 0.85, sl)), storm);
	}
	if (lit > 0.001) {
		c = c * (1.0 + lit * 1.3 * vec3(0.7, 0.9, 1.2)) + vec3(0.02, 0.035, 0.06) * lit;
	}
	if (mono > 0.001) {
		float ml = luma(c);
		c = mix(c, clamp((vec3(ml) - 0.18) * 1.5 + 0.18, 0.0, 1.0) * vec3(0.85, 0.95, 1.15), mono);
	}
	c = mix(floor(c * 40.0 + 0.5) / 40.0, c, nitido);
	vec2 inside = step(vec2(0.0), uv) * step(uv, vec2(1.0));
	c *= inside.x * inside.y;
	COLOR = vec4(c, 1.0);
}
