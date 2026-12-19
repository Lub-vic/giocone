shader_type sky;
// Il cielo sopra la conca della Cosa (W3DSkin._cielo_conca), scelto con `tipo`:
//  1 SCELTO: il cielo infettato, vene rosso-viola che convergono in un cuore luminoso dietro la tana
//  2 di riserva: la luna enorme, bassa e mangiata dall'ombra, nubi in corsa e lampi lontani
//  0 scartato (lo squarcio non si spiega), tenuto solo come prova
// Il nord (dove guarda la camera dello scontro, verso il nido) e' -z.

uniform int tipo = 0;
uniform vec3 alto : source_color = vec3(0.02, 0.025, 0.05);
uniform vec3 orizzonte : source_color = vec3(0.09, 0.11, 0.12);
uniform float lampo = 0.0;          // 0..1, lo accende lo script
uniform float morente = 0.0;        // 0..1: la Cosa muore e il cielo torna una notte qualunque

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(13.1, 7.7);
		a *= 0.5;
	}
	return v;
}
float creste(vec2 p) {      // linee sottili e ramificate (vene, crepe)
	float v = 0.0;
	float a = 0.6;
	for (int i = 0; i < 4; i++) {
		v += a * pow(1.0 - abs(noise(p) * 2.0 - 1.0), 6.0);
		p = p * 2.1 + vec2(5.3, 1.9);
		a *= 0.55;
	}
	return v;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float e = d.y;
	float az = atan(d.x, -d.z);                 // 0 = nord
	float t = TIME;
	vec3 col = mix(orizzonte, alto, pow(clamp(e, 0.0, 1.0), 0.55));
	// nuvole su un piano alto, in corsa lenta
	vec2 uv = d.xz / max(e + 0.08, 0.06);
	float nub = fbm(uv * 0.45 + vec2(t * 0.012, t * 0.004));
	float nub2 = fbm(uv * 1.3 - vec2(t * 0.02, 0.0));
	float coperto = smoothstep(0.42, 0.78, nub * 0.75 + nub2 * 0.35);
	float sopra = smoothstep(-0.05, 0.25, e);
	vec3 nuvola = mix(alto * 0.6, orizzonte * 0.9, 0.5 + 0.5 * nub2);

	if (tipo == 0) {
		// lo squarcio: una crepa storta e verticale sopra il nido, sfrangiata; luce verde che pulsa e illumina le nuvole
		float ec = e - 0.42;
		float asse = az + 0.18 * ec + 0.07 * (fbm(vec2(e * 7.0, 3.0)) - 0.5) + 0.025 * sin(e * 23.0);
		float largo = 0.06 * clamp(1.0 - abs(ec) / 0.36, 0.0, 1.0) * (0.7 + 0.6 * fbm(vec2(e * 15.0, 9.0)));
		float dist = abs(asse);
		float battito = 0.75 + 0.25 * sin(t * 1.7) + 0.15 * sin(t * 4.3);
		float cuore = smoothstep(largo, largo * 0.3, dist);
		float alone = exp(-dist * 9.0) * clamp(1.0 - abs(ec) / 0.6, 0.0, 1.0);
		float vene = creste(vec2(az * 9.0, e * 9.0) + vec2(0.0, t * 0.05)) * exp(-dist * 5.0) * smoothstep(0.0, 0.3, e);
		vec3 verde = vec3(0.35, 1.0, 0.45);
		col = mix(col, nuvola + verde * alone * 0.9 * battito, coperto * sopra);
		col += verde * alone * 0.25 * battito;
		col += verde * vene * 0.5 * battito;
		col = mix(col, vec3(0.75, 1.0, 0.7) * 1.6 * battito, cuore);
	} else if (tipo == 1) {
		// il cielo infettato: vene rosso-viola che crescono dal nord e attraversano le nuvole, pulsando
		vec2 q = uv * 0.7 + vec2(t * 0.01, 0.0);
		float v = creste(q * 1.6 + fbm(q) * 1.5);
		float dal_nord = clamp(1.0 - abs(az) / 2.2, 0.0, 1.0);
		float battito = 0.7 + 0.3 * sin(t * 1.3 - length(q) * 2.0);
		vec3 carne = vec3(0.55, 0.06, 0.2);
		col = mix(col, nuvola * vec3(0.8, 0.6, 0.75), coperto * sopra);
		// il cuore dell'infezione, basso a nord dietro la tana: le vene ci convergono e si accendono,
		// la Cosa ci si staglia contro scura (niente squarcio da spiegare: e' il contagio che parte da lei)
		vec2 cq = vec2(az * 1.3, (e - 0.16) * 1.8);
		float dc = length(cq);
		float cuore = exp(-dc * 3.2);
		float vicino = exp(-dc * 1.4);
		float vc = creste(vec2(atan(cq.y, cq.x) * 3.0, log(dc + 0.05) * 4.0 - t * 0.12));
		col += carne * v * dal_nord * sopra * battito * (0.9 + 2.2 * vicino);
		col += vec3(1.0, 0.25, 0.5) * vc * vicino * battito * 0.9;
		col += vec3(0.95, 0.3, 0.55) * cuore * battito * 1.3;
		col += vec3(1.0, 0.75, 0.85) * exp(-dc * 9.0) * battito * 0.9;
		col += vec3(0.25, 0.02, 0.1) * exp(-abs(e - 0.05) * 6.0) * dal_nord * 0.5;
		// la luna velata dietro le vene
		vec3 ld = normalize(vec3(0.35, 0.55, -0.75));
		float a = acos(clamp(dot(d, ld), -1.0, 1.0));
		col += vec3(0.6, 0.55, 0.6) * (smoothstep(0.07, 0.06, a) * 0.5 + exp(-a * 9.0) * 0.25) * (1.0 - coperto * 0.7);
	} else if (tipo == 2) {
		// la luna enorme, bassa a nord-est, una falce larga: il resto e' mangiato dall'ombra
		vec3 ld = normalize(vec3(0.42, 0.16, -0.9));
		float r = 0.24;
		float a = acos(clamp(dot(d, ld), -1.0, 1.0));
		vec3 ombra_d = normalize(ld + vec3(-0.12, 0.05, -0.02));
		float a2 = acos(clamp(dot(d, ombra_d), -1.0, 1.0));
		float disco = smoothstep(r, r - 0.004, a);
		float mangiata = smoothstep(r * 0.98, r * 0.98 - 0.01, a2);
		vec2 mu = (d.xy - ld.xy) * 9.0;
		float crateri = 0.75 + 0.25 * fbm(mu * 1.5);
		vec3 luna = vec3(0.82, 0.8, 0.7) * crateri;
		col += vec3(0.5, 0.55, 0.6) * exp(-a * 3.0) * 0.35;
		col = mix(col, mix(luna, vec3(0.06, 0.05, 0.06), mangiata), disco);
		// nubi in corsa davanti, piu' veloci
		float corsa = smoothstep(0.5, 0.8, fbm(uv * 0.6 + vec2(t * 0.05, t * 0.01)));
		col = mix(col, nuvola * 0.9, corsa * sopra * 0.85);
		col += vec3(0.6, 0.65, 0.8) * lampo * (0.4 + 0.6 * coperto) * sopra;
	}
	// sotto l'orizzonte e' buio: dove il terreno finisce non deve passare luce sotto le radici
	col = mix(col, vec3(0.012, 0.008, 0.012), 1.0 - smoothstep(-0.05, 0.015, e));
	vec3 notte = mix(vec3(0.05, 0.065, 0.11), vec3(0.008, 0.012, 0.03), pow(clamp(e, 0.0, 1.0), 0.55));
	notte = mix(notte, notte * 1.6, coperto * sopra * 0.5);
	COLOR = mix(col, notte, morente);
}
