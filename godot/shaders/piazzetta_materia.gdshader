shader_type spatial;
// La materia della piazzetta: ogni superficie ha una grana dipinta a pixel (16 per cella, la misura del gioco) con il suo
// rilievo, quanto e' liscia e quanto e' bagnata. Non c'e' luce finta: chiaro e scuro vengono solo dalle luci della scena.
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform int tipo = 0;              // 0 pietra, 1 legno, 2 coccio, 3 intonaco, 4 ferro, 5 terra, 6 stoffa, 7 pelle, 8 cuoio
uniform vec4 tinta : source_color = vec4(1.0);
uniform bool usa_vertici = true;   // il colore di ogni pezzo e' nei vertici
uniform bool figura = false;       // personaggi: niente UV, la grana segue il corpo a riposo e le facce sono piatte
uniform float texel = 16.0;
uniform float rilievo = 1.0;
uniform float ruvido = 0.85;
uniform float metallo = 0.0;
uniform float bagnato = 0.0;
uniform float vento = 0.0;         // stoffe: UV2.x dice quanto e' libero il punto (0 = legato)
uniform vec3 luce_propria = vec3(0.0);

varying vec3 riposo;
varying vec3 mondo;
varying float sorte;

float h1(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y);
}

float alto(vec2 c) {               // altezza della grana, 0..1
	if (tipo == 0) return vn(c * 0.16) * 0.55 + vn(c * 0.45 + 7.0) * 0.3 + step(0.93, h1(c)) * -0.35 + 0.1;
	if (tipo == 1) {
		float piega = vn(c * vec2(0.05, 0.09)) * 5.0;
		return 0.5 + 0.35 * sin((c.y + piega) * 1.9) * vn(c * vec2(0.09, 0.4)) - step(0.90, vn(c * vec2(0.07, 0.9) + 31.0)) * 0.6;
	}
	if (tipo == 2) return vn(c * 0.3) * 0.5 + h1(c) * 0.22 + 0.2;
	if (tipo == 3) return vn(c * 0.11) * 0.6 + vn(c * 0.5) * 0.25 - smoothstep(0.045, 0.0, abs(vn(c * 0.09 + 50.0) - 0.5)) * 0.5;
	if (tipo == 4) return 0.5 + (h1(vec2(floor(c.x * 0.2), c.y)) - 0.5) * 0.3 + vn(c * 0.3) * 0.25;
	if (tipo == 5) return vn(c * 0.12) * 0.6 + vn(c * 0.5) * 0.3 + step(0.94, h1(c)) * 0.35;
	if (tipo == 6) return 0.5 + (mod(c.x + c.y, 2.0) - 0.5) * 0.16 + (vn(c * vec2(0.5, 0.08)) - 0.5) * 0.5;
	if (tipo == 7) return 0.5 + (vn(c * 0.5) - 0.5) * 0.25;
	return vn(c * 0.35) * 0.6 + 0.2;
}

void vertex() {
	riposo = VERTEX;
	sorte = UV2.y;
	if (vento > 0.0) {
		float lib = UV2.x * vento;
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float r = 0.65 + 0.35 * sin(TIME * 0.7 + w.x * 0.2);
		VERTEX += vec3(sin(TIME * 2.3 + w.x * 1.7 + w.y * 1.3) * 0.10, sin(TIME * 3.1 + w.z * 2.1 + w.x * 2.6) * 0.09, sin(TIME * 2.6 + w.x * 2.2 - w.y * 2.0) * 0.26 + 0.12) * lib * r;
	}
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = NORMAL; vec3 t = TANGENT; vec3 b = BINORMAL;
	vec2 uv = UV;
	if (figura || vento > 0.0) {
		n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		if (dot(n, VIEW) < 0.0) n = -n;
	}
	if (figura) {
		vec3 a = abs(normalize(cross(dFdx(riposo), dFdy(riposo))));
		uv = a.y > max(a.x, a.z) ? riposo.xz : (a.x > a.z ? riposo.zy : riposo.xy);
		t = normalize(cross(n, abs(n.y) < 0.9 ? vec3(0, 1, 0) : vec3(1, 0, 0)));
		b = cross(n, t);
	} else if (vento > 0.0) {
		t = normalize(cross(n, vec3(0.0, 0.3, 1.0))); b = cross(n, t);
	}
	vec2 c = floor(uv * texel);
	float h = alto(c);
	vec2 g = vec2(alto(c + vec2(1, 0)) - h, alto(c + vec2(0, 1)) - h) * rilievo;
	vec3 col = tinta.rgb;
	if (usa_vertici) col *= COLOR.rgb;
	col *= 0.62 + h * 0.76;
	float rug = ruvido;
	float met = metallo;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	float su = smoothstep(0.35, 0.9, wn.y);
	if (tipo == 3) {               // colature sotto le gronde e muffa al piede
		float col_g = smoothstep(0.55, 0.85, vn(vec2(c.x * 0.35, c.y * 0.02) + sorte * 9.0));
		col *= mix(vec3(1.0), vec3(0.52, 0.50, 0.44), col_g * 0.8);
		col = mix(col, vec3(0.05, 0.065, 0.03), smoothstep(1.0, 0.1, mondo.y + vn(c * 0.2) * 0.5) * 0.7);
	}
	if (tipo == 4) {               // ruggine dove l'acqua si ferma
		float ru = smoothstep(0.5, 0.75, vn(c * 0.22 + sorte * 20.0));
		col = mix(col, vec3(0.20, 0.075, 0.03) * (0.6 + h * 0.6), ru);
		met *= 1.0 - ru * 0.8; rug = mix(rug, 0.9, ru);
	}
	if (tipo == 1) col = mix(col, vec3(dot(col, vec3(0.33))) * vec3(0.95, 1.0, 1.05), su * 0.35);   // il legno al sole ingrigisce
	// bagnato: piu' scuro e lucido, a macchie grandi nel mondo e nei punti bassi della grana
	float w = bagnato * su * smoothstep(0.25, 0.7, vn(floor(mondo.xz * texel) / texel * 0.45 + 3.0) + (0.5 - h) * 0.35);
	col *= mix(1.0, 0.55, w);
	rug = mix(rug, 0.2, w);
	g *= 1.0 - w * 0.45;
	ALBEDO = col;
	ROUGHNESS = clamp(rug + (0.5 - h) * 0.15, 0.08, 1.0);
	METALLIC = met;
	SPECULAR = mix(0.35, 0.6, w);
	NORMAL = normalize(n - t * g.x * 1.1 - b * g.y * 1.1);
	EMISSION = luce_propria;
}
