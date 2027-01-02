shader_type sky;
// Il cielo del mondo aperto: sera cupa, qualche stella a quadretti, una luna pallida e nuvole lente.
// Sotto l'orizzonte resta il nero di sempre, cosi' la vista dall'alto non cambia.

uniform vec3 colore_sotto : source_color = vec3(0.012, 0.010, 0.020);
uniform vec3 colore_orizzonte : source_color = vec3(0.150, 0.165, 0.245);
uniform vec3 colore_fascia : source_color = vec3(0.185, 0.130, 0.190);
uniform vec3 colore_alto : source_color = vec3(0.030, 0.038, 0.090);
uniform vec3 colore_nuvole : source_color = vec3(0.100, 0.105, 0.145);
// di giorno: un cielo coperto, grigio e spento
uniform vec3 giorno_orizzonte : source_color = vec3(0.345, 0.375, 0.435);
uniform vec3 giorno_alto : source_color = vec3(0.175, 0.215, 0.300);
uniform vec3 giorno_nuvole : source_color = vec3(0.260, 0.280, 0.330);
// alba e tramonto: una brace bassa sotto il viola
uniform vec3 brace_orizzonte : source_color = vec3(0.440, 0.225, 0.170);
uniform vec3 brace_alto : source_color = vec3(0.105, 0.080, 0.165);
uniform float giorno = 0.0;
uniform float crepuscolo = 0.0;
uniform vec3 tinta = vec3(1.0);      // l'era del Cronotone colora anche il cielo
uniform float nuvole = 0.35;         // quanto cielo coprono (0 sereno, 1 tutto)
uniform float lampo = 0.0;
uniform float luna_vis = 1.0;       // 0: notte senza luna (la missione furtiva)
uniform float tempesta = 0.0;       // la tempesta delle cutscene: nuvole a strati, bordi accesi dai lampi interni, orizzonte livido

float caso3(vec3 p) {
	p = fract(p * vec3(443.897, 441.423, 437.195));
	p += dot(p, p.yzx + 19.19);
	return fract((p.x + p.y) * p.z);
}

float caso2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float morbido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(caso2(i), caso2(i + vec2(1.0, 0.0)), f.x), mix(caso2(i + vec2(0.0, 1.0)), caso2(i + vec2(1.0, 1.0)), f.x), f.y);
}

float nubi(vec2 p) {
	float v = 0.0;
	float a = 0.55;
	for (int i = 0; i < 4; i++) {
		v += morbido(p) * a;
		p = p * 2.07 + vec2(11.3, 5.7);
		a *= 0.5;
	}
	return v;
}

// una manciata di stelle: la direzione si divide in celle e in poche di queste c'e' un quadratino acceso
float stelle(vec3 d, float scala, float soglia, float tempo) {
	vec3 p = d * scala;
	vec3 c = floor(p);
	float h = caso3(c);
	if (h < soglia) {
		return 0.0;
	}
	// il centro si riporta sulla volta: un puntino di uno o due pixel, sempre intero (i cubetti tagliati sembravano pixel rotti)
	vec3 centro = normalize(c + 0.3 + 0.4 * vec3(caso3(c + 11.0), caso3(c + 17.0), caso3(c + 23.0)));
	vec3 suo = fract(centro * scala);
	if (floor(centro * scala) != c || min(min(suo.x, suo.y), suo.z) < 0.15 || max(max(suo.x, suo.y), suo.z) > 0.85) {
		return 0.0;
	}
	float punto = step(length(d - centro), caso3(c + 29.0) > 0.86 ? 0.0021 : 0.0012);
	float forza = 0.35 + 0.65 * caso3(c + 7.0);
	float trema = 0.78 + 0.22 * sin(tempo * (0.8 + 2.5 * caso3(c + 3.0)) + h * 91.0);
	return punto * forza * trema;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float su = d.y;
	vec3 orizzonte = mix(colore_orizzonte, giorno_orizzonte, giorno);
	vec3 alto = mix(colore_alto, giorno_alto, giorno);
	alto = mix(alto, brace_alto, crepuscolo * 0.8);
	vec3 col = mix(orizzonte, alto, smoothstep(0.0, 0.55, su));
	col = mix(col, colore_fascia, (1.0 - smoothstep(0.02, 0.22, su)) * 0.55 * (1.0 - giorno));
	col = mix(col, brace_orizzonte, (1.0 - smoothstep(0.0, 0.28, su)) * crepuscolo * 0.85);

	float coperto = 0.0;
	if (su > 0.0) {
		vec2 uv = d.xz / (su + 0.18) * 1.15 + vec2(TIME * 0.006, TIME * 0.0025);
		float n = nubi(uv);
		coperto = smoothstep(0.78 - nuvole * 0.62, 1.02 - nuvole * 0.55, n) * smoothstep(0.0, 0.12, su);
		coperto = max(coperto, smoothstep(0.75, 1.0, nuvole) * 0.8);

		float visibili = (1.0 - coperto) * smoothstep(0.03, 0.22, su);
		float s = stelle(d, 95.0, 0.965, TIME) + stelle(d, 55.0, 0.985, TIME * 0.7) * 1.4;
		col += vec3(0.78, 0.84, 1.0) * s * visibili * (1.0 - 0.88 * smoothstep(0.3, 0.85, giorno));      // di giorno restano appena

		// la luna: disco pallido con un alone
		vec3 luna = normalize(vec3(-0.42, 0.40, -0.81));
		float a = acos(clamp(dot(d, luna), -1.0, 1.0));
		float disco = 1.0 - smoothstep(0.030, 0.033, a);
		vec3 faccia = vec3(0.60, 0.63, 0.70) * (0.82 + 0.3 * morbido((d.xy - luna.xy) * 150.0));
		col = mix(col, faccia, disco * (1.0 - coperto * 0.9) * (1.0 - 0.55 * giorno) * luna_vis);      // di giorno e' un disco smorto
		col += vec3(0.10, 0.12, 0.19) * (1.0 - smoothstep(0.03, 0.30, a)) * 0.55 * (1.0 - coperto * 0.7) * luna_vis;

		vec3 tono = mix(mix(colore_nuvole, giorno_nuvole, giorno), brace_alto * 1.35, crepuscolo * 0.6);
		vec3 nuv = tono * (0.72 + 0.5 * morbido(uv * 3.1));
		col = mix(col, nuv, coperto * 0.9);
		col += vec3(0.55, 0.62, 0.85) * lampo * (0.25 + 0.75 * coperto);
		if (tempesta > 0.0) {
			// tre strati di nuvole che scorrono a velocita diverse: il basso scuro e pesante, l alto strappato
			float k = 1.0 / (su + 0.12);
			vec2 u1 = d.xz * k * 0.9 + vec2(TIME * 0.018, TIME * 0.007);
			vec2 u2 = d.xz * k * 1.9 + vec2(-TIME * 0.026, TIME * 0.011) + 5.0;
			vec2 u3 = d.xz * k * 3.6 + vec2(TIME * 0.04, -TIME * 0.015) + 11.0;
			float a1 = nubi(u1);
			float a2 = nubi(u2);
			float a3 = nubi(u3);
			float massa = smoothstep(0.30, 0.78, a1 * 0.7 + a2 * 0.35);
			float bordo = clamp(a2 - a1 * 0.6 + a3 * 0.3 - 0.08, 0.0, 1.0);
			vec3 buio = vec3(0.012, 0.014, 0.030);
			vec3 chiaro = vec3(0.20, 0.23, 0.34);
			vec3 nube = mix(buio, chiaro, bordo * bordo * 1.4);
			// dentro le nuvole lampeggia a intervalli diversi per ogni zona del cielo
			vec2 zona = floor(d.xz * k * 0.45 + 3.0);
			float ritmo = caso2(zona) * 6.28;
			float guizzo = pow(max(sin(TIME * (1.7 + caso2(zona + 3.0) * 2.0) + ritmo), 0.0), 18.0) * step(0.55, caso2(zona + 9.0));
			nube += vec3(0.50, 0.58, 0.95) * guizzo * (0.3 + 0.7 * a2) * 1.3;
			nube += vec3(0.45, 0.52, 0.85) * lampo * (0.4 + 0.6 * a3);
			float tela = massa * smoothstep(0.0, 0.06, su) * 0.97;
			col = mix(col, nube, tela * tempesta);
			// all orizzonte un velo livido: il temporale lontano che si spegne dietro i tetti
			float velo = 1.0 - smoothstep(0.0, 0.32, su);
			col += vec3(0.10, 0.12, 0.22) * velo * tempesta * (0.6 + 0.8 * a1);
		}
	}
	col = mix(colore_sotto, col, smoothstep(-0.10, 0.015, su));
	COLOR = col * tinta;
}
