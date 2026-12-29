shader_type canvas_item;
// IL MENU INIZIALE: lo splash (assets/ui/splash.png) che si muove. Tutto a 480x270: la bolla azzurra col quadrante, quella
// dorata con la clessidra, quella piccola, onde, scie, ingranaggi e il fulmine che va dalla bolla dorata alla voce scelta.
uniform float t = 0.0;
uniform vec2 centro = vec2(240.0, 160.0);   // la bolla grande
uniform float raggio = 84.0;
uniform vec2 oro = vec2(67.0, 205.0);       // la bolla dorata
uniform float raggio_oro = 34.0;
uniform vec2 piccola = vec2(436.0, 36.0);
uniform vec2 scelta = vec2(150.0, 130.0);   // dove arriva il fulmine
uniform float scossa = 0.0;                 // 1 = la voce e' appena cambiata
uniform float velo = 0.0;                   // impostazioni aperte dal titolo: sfondo abbassato

const vec3 AZZURRO = vec3(0.42, 0.82, 1.0);
const vec3 DORATO = vec3(1.0, 0.70, 0.30);

float h1(float x) { return fract(sin(x * 127.1) * 43758.5453); }
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
float riga(float d, float w) { return 1.0 - smoothstep(w, w + 1.0, abs(d)); }
float segmento(vec2 p, vec2 a, vec2 b, float w) {
	vec2 ba = b - a;
	float k = clamp(dot(p - a, ba) / dot(ba, ba), 0.0, 1.0);
	return riga(length(p - a - ba * k), w);
}
// raggio di luce lungo il bordo: piu' acceso da una parte, come nello splash
float arco(float a, float da, float quanto) { return smoothstep(quanto, 0.0, abs(mod(a - da + PI, TAU) - PI)); }

float onde(float r, float primo, float passo, float vel, float fino) {
	float s = 0.0;
	for (int i = 0; i < 4; i++) {
		float q = fract(float(i) * 0.25 + t * vel);
		s += riga(r - primo - q * passo * 4.0, 0.15) * smoothstep(0.0, 0.10, q) * (1.0 - q);
	}
	return s * (1.0 - smoothstep(fino * 0.7, fino, r));
}

float tacche(vec2 p, float r, float R, float n, float lunga) {
	float a = atan(p.x, -p.y);
	float k = a / TAU * n;
	float vicina = floor(k + 0.5);
	float d = abs(k - vicina) * TAU / n * r;
	float cinque = step(abs(mod(vicina + 0.5, 5.0) - 0.5), 0.1);
	float l = lunga * mix(1.0, 1.7, cinque);
	return (1.0 - smoothstep(0.25, 0.95, d)) * step(R - l, r) * step(r, R) * mix(0.55, 1.0, cinque);
}

float ingranaggio(vec2 p, float R, float giro) {
	float r = length(p);
	float a = atan(p.y, p.x) + giro;
	float d = R + 3.5 * smoothstep(-0.25, 0.25, sin(a * 9.0));
	float s = riga(r - d, 0.3) + riga(r - R * 0.42, 0.3);
	float k = abs(fract(a / TAU * 5.0) - 0.5) * TAU / 5.0 * r;
	s += (1.0 - smoothstep(0.4, 1.3, abs(k - 1.5))) * step(R * 0.42, r) * step(r, R * 0.86);
	s += riga(r - R * 0.86, 0.2);
	return min(s, 1.0);
}

void fragment() {
	vec2 p = floor(UV * vec2(480.0, 270.0)) + 0.5;
	vec3 c = vec3(0.022, 0.011, 0.050);
	// nebbie: porpora a sinistra, verde acqua a destra
	c += vec3(0.105, 0.012, 0.095) * smoothstep(0.50, 0.85, vn(p / 42.0 + vec2(t * 0.03, 0.0))) * smoothstep(250.0, 20.0, p.x);
	c += vec3(0.010, 0.050, 0.085) * smoothstep(0.50, 0.85, vn(p / 46.0 + vec2(-t * 0.025, 7.0))) * smoothstep(230.0, 460.0, p.x);

	// ingranaggi negli angoli, appena visibili
	float ig = ingranaggio(p - vec2(45.0, 6.0), 24.0, t * 0.10) + ingranaggio(p - vec2(434.0, 262.0), 22.0, -t * 0.12) + ingranaggio(p - vec2(484.0, 246.0), 17.0, t * 0.155 + 0.2);
	c += vec3(0.16, 0.17, 0.30) * ig * 0.50;

	vec2 q = p - centro;
	float r = length(q);
	float a = atan(q.y, q.x);

	// scie che escono dalla bolla grande, a trattini
	float settore = floor(a / TAU * 84.0);
	float caso = h1(settore + 3.0);
	float da = 96.0 + fract(caso * 7.0 + t * (0.020 + 0.035 * h1(settore + 11.0))) * 220.0;
	float da2 = 96.0 + fract(caso * 13.0 + 0.4 + t * (0.016 + 0.03 * h1(settore + 29.0))) * 220.0;
	float mezzo = (settore + 0.5 + (caso - 0.5) * 0.7) / 84.0 * TAU;
	float traverso = abs(sin(a - mezzo)) * r;
	float lungo = 4.0 + 9.0 * h1(settore + 5.0);
	float scia = (1.0 - smoothstep(0.3, 1.1, traverso)) * (step(abs(r - da), lungo * 0.5) + step(abs(r - da2), lungo * 0.35));
	c += mix(AZZURRO, vec3(1.0, 0.85, 0.70), h1(settore + 17.0)) * scia * 0.62 * smoothstep(92.0, 130.0, r) * step(0.25, h1(settore + 41.0));

	// onde
	c += vec3(0.30, 0.48, 0.70) * onde(r, raggio + 6.0, 46.0, 0.030, 250.0) * 0.85;

	// LA BOLLA GRANDE
	float dentro = 1.0 - smoothstep(raggio - 1.0, raggio, r);
	c = mix(c, vec3(0.008, 0.012, 0.030), dentro * 0.93);
	float fuori = max(r - raggio, 0.0);
	c += vec3(0.16, 0.36, 0.72) * exp(-fuori / 17.0) * (1.0 - dentro) * (0.48 + 0.08 * sin(t * 1.3));
	c += vec3(0.05, 0.16, 0.30) * exp(-(raggio - min(r, raggio)) / 10.0) * dentro;
	// il globo che gira dentro
	vec2 s = q / raggio;
	float fondo = sqrt(max(1.0 - s.y * s.y, 0.0001));
	float griglia = 0.0;
	for (int i = 0; i < 6; i++) {
		float lon = (float(i) / 6.0) * PI + t * 0.07;
		griglia += riga((s.x - cos(lon) * fondo) * raggio, 0.1);
	}
	griglia += riga((abs(fract(s.y * 2.6 + 0.5) - 0.5)) / 2.6 * raggio, 0.05);
	c += vec3(0.10, 0.20, 0.30) * min(griglia, 1.0) * dentro * 0.32;
	c += vec3(0.62, 0.80, 0.95) * tacche(q, r, raggio - 5.0, 60.0, 5.0) * 0.62;
	c += vec3(0.62, 0.74, 0.92) * riga(r - raggio * 0.80, 0.1) * (0.16 + 0.75 * max(arco(a, -2.0 + t * 0.21, 1.3), arco(a, 0.9 - t * 0.13, 0.9)));
	// lancette: il tempo va all'indietro
	float sec = floor(t * 2.0) + smoothstep(0.0, 0.25, fract(t * 2.0));
	float am = -t * 0.105;
	float ao = -t * 0.031 + 2.4;
	float as = -sec * TAU / 60.0;
	float lame = segmento(q, vec2(0.0), vec2(sin(ao), -cos(ao)) * raggio * 0.44, 0.7) * 0.36 + segmento(q, vec2(0.0), vec2(sin(am), -cos(am)) * raggio * 0.72, 0.4) * 0.36
			+ segmento(q, -vec2(sin(as), -cos(as)) * 9.0, vec2(sin(as), -cos(as)) * raggio * 0.76, 0.0) * 0.30;
	c += vec3(0.42, 0.62, 0.80) * min(lame, 1.0) * dentro;
	// il bordo, piu' acceso in alto a sinistra e in basso, col riflesso che scivola
	float bordo = riga(r - raggio, 0.75);
	c += AZZURRO * bordo * (0.80 + 0.5 * max(arco(a, -2.35 + 0.3 * sin(t * 0.4), 0.9), arco(a, 1.7, 0.9)));
	c += AZZURRO * riga(r - raggio - 7.0, 0.1) * 0.75 * max(arco(a, -0.6 - t * 0.17, 0.7), arco(a, 1.2 - t * 0.17, 0.5));
	vec2 stella = p - centro - vec2(cos(-2.35 + 0.3 * sin(t * 0.4)), sin(-2.35 + 0.3 * sin(t * 0.4))) * raggio;
	float brilla = 0.75 + 0.25 * sin(t * 2.7);
	c += vec3(0.85, 0.92, 1.0) * brilla * (exp(-dot(stella, stella) / 5.0) + exp(-abs(stella.y) * 1.6) * exp(-abs(stella.x) / 46.0) * 0.42 + exp(-abs(stella.x) * 1.8) * exp(-abs(stella.y) / 16.0) * 0.32);

	// LA BOLLA DORATA con la clessidra
	vec2 g = p - oro;
	float rg = length(g);
	float ag = atan(g.y, g.x);
	float dg = 1.0 - smoothstep(raggio_oro - 1.0, raggio_oro, rg);
	c += vec3(0.62, 0.36, 0.12) * onde(rg, raggio_oro + 4.0, 11.0, 0.055, 78.0);
	c = mix(c, vec3(0.040, 0.022, 0.014), dg * 0.95);
	float carica = 0.65 + 0.35 * sin(t * 2.1) + scossa * 0.9;
	c += vec3(0.75, 0.36, 0.10) * exp(-max(rg - raggio_oro, 0.0) / 7.0) * (1.0 - dg) * 0.62 * carica;
	c += vec3(0.95, 0.78, 0.50) * tacche(g, rg, raggio_oro - 3.0, 40.0, 2.4) * 0.60;
	c += DORATO * riga(rg - raggio_oro, 0.7) * (0.95 + 0.3 * arco(ag, -1.6 + t * 0.5, 1.0));
	c += DORATO * riga(rg - raggio_oro - 5.0, 0.1) * 0.8 * arco(ag, 2.4 + t * 0.32, 0.9);
	float gira = smoothstep(0.90, 1.0, fract(t / 9.0)) * PI;      // ogni nove secondi si capovolge
	vec2 cl = mat2(vec2(cos(gira), sin(gira)), vec2(-sin(gira), cos(gira))) * g;
	float sabbia = fract(t / 9.0) / 0.90;
	float largo = abs(cl.y) * 0.80 + 0.6;
	float vetro = step(abs(cl.y), 12.5) * riga(abs(cl.x) - largo, 0.1) + step(abs(cl.x), 11.0) * riga(abs(cl.y) - 12.5, 0.4);
	float piena = step(abs(cl.x), largo - 0.8) * step(abs(cl.y), 12.0) * max(step(cl.y, 0.0) * step(-11.0 * (1.0 - min(sabbia, 1.0)), cl.y), step(0.0, cl.y) * step(12.0 - 9.0 * min(sabbia, 1.0), cl.y));
	piena = max(piena, step(abs(cl.x), 0.6) * step(0.0, cl.y) * step(cl.y, 12.0) * step(sabbia, 1.0));
	c += DORATO * (min(vetro, 1.0) * 0.72 + piena * 0.50);

	// LA BOLLA PICCOLA
	vec2 b = p - piccola;
	float rb = length(b);
	float db = 1.0 - smoothstep(17.0, 18.0, rb);
	c += vec3(0.20, 0.40, 0.62) * onde(rb, 22.0, 7.0, 0.07, 56.0);
	c = mix(c, vec3(0.010, 0.022, 0.040), db * 0.95);
	c += AZZURRO * (riga(rb - 18.5, 1.3) * 0.95 + exp(-max(rb - 19.0, 0.0) / 5.0) * (1.0 - db) * 0.55);
	float ab = t * 0.9;
	c += vec3(0.85, 0.95, 1.0) * segmento(b, -vec2(cos(ab), sin(ab)) * 11.0, vec2(cos(ab), sin(ab)) * 13.0, 0.35) * 0.85;

	// IL FULMINE: dalla bolla dorata alla voce scelta; guizza, si spegne, riparte
	vec2 dir = normalize(scelta - oro);
	vec2 inizio = oro + dir * raggio_oro;
	vec2 via = scelta - inizio;
	float ll = length(via);
	float k = dot(p - inizio, dir) / ll;
	float passo = floor(t * 14.0);
	float x = k * 11.0;
	float tesa = smoothstep(0.0, 0.12, k) * smoothstep(1.0, 0.88, k);
	float z1 = mix(h2(vec2(floor(x), passo)), h2(vec2(floor(x) + 1.0, passo)), fract(x)) - 0.5;
	float z2 = mix(h2(vec2(floor(x * 2.0), passo + 40.0)), h2(vec2(floor(x * 2.0) + 1.0, passo + 40.0)), fract(x * 2.0)) - 0.5;
	float lato = dot(p - inizio, vec2(-dir.y, dir.x));
	float vivo = max(step(0.42, h1(floor(t * 5.0))) * (0.55 + 0.45 * h1(passo)), scossa) * step(0.0, k) * step(k, 1.0);
	float f1 = lato - (z1 * 15.0 + z2 * 5.0) * tesa;
	float f2 = lato - (z2 * 17.0 - z1 * 6.0) * tesa;
	c += mix(DORATO, vec3(0.95, 0.92, 1.0), clamp(k + 0.25, 0.0, 1.0)) * (riga(f1, 0.25) + riga(f2, 0.0) * 0.40 + exp(-abs(f1) / 3.0) * 0.22) * vivo;

	c *= 1.0 - 0.45 * smoothstep(170.0, 300.0, length((p - vec2(240.0, 135.0)) * vec2(1.0, 1.25)));
	COLOR = vec4(c * mix(1.0, 0.22, velo), 1.0);
}
