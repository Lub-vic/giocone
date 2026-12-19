shader_type spatial;
// LA LAVA DELLE FORGE (forge_colpo.gd): un mare arancione acceso con placche di crosta che galleggiano e si spezzano.
// Le placche sono celle irregolari (distanza esatta dal bordo, niente giunti ne' quadretti): in mezzo la crosta e' rosso
// bruno e un po' incandescente, lungo i bordi la lava fusa esce gialla; alcune placche sono sottili e brillano, altre
// sono sciolte del tutto. Tutto per pixel e in movimento lento con la corrente.
// Si piega come il resto del mondo: stessa curvatura e stessa bolla di w3d.gdshader (w3d_curve, il parametro globale che
// W3DSkin aggiorna ogni fotogramma) e si spegne con la distanza come lui. Colori lineari come quelli per vertice del gioco.
render_mode world_vertex_coords, cull_disabled, specular_disabled, diffuse_lambert;

global uniform vec3 w3d_player;
global uniform vec3 w3d_curve;                    // x = curvatura, y = inizio bolla, z = fine bolla
uniform vec2 scorre = vec2(0.05, 0.02);           // la corrente: celle al secondo
uniform float placche = 0.62;                     // quante placche di crosta per cella (piu' alto = piu' piccole)
uniform vec3 crosta = vec3(0.26, 0.04, 0.014);   // la crosta fredda: rosso bruno, non nera (lineare: il verde pesa molto)
uniform vec3 brace = vec3(0.95, 0.15, 0.014);     // la lava fusa
uniform vec3 bianco = vec3(1.0, 0.36, 0.05);      // dove e' piu' calda
uniform float luce = 1.0;                         // quanto brilla tutta
uniform float accesa = 0.0;                       // 0..1: piu' fusa, meno crosta (la colata che insegue ne ha poca)
uniform float floor_min = 0.5;                    // come lo shader del mondo: il buio lontano non e' mai totale

varying vec3 wpos;

// hash senza seni: stessa risposta su ogni scheda, anche lontano dall'origine
float h1(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
vec2 h2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1.0, 0.0)), f.x), mix(h1(i + vec2(0.0, 1.0)), h1(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		s += vn(p) * a;
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return s;
}
float fbm2(vec2 p) {
	return vn(p) * 0.65 + vn(p * 2.03 + vec2(1.7, 9.2)) * 0.35;
}

void vertex() {
	wpos = VERTEX;
	vec2 d = VERTEX.xz - w3d_player.xz;
	float dist = length(d);
	float f = smoothstep(w3d_curve.y, w3d_curve.z, dist);
	VERTEX.y -= w3d_curve.x * dist * dist + f * 18.0;
}

void fragment() {
	float t = TIME;
	vec2 p = wpos.xz - scorre * t;
	// la corrente storce tutto: isole di crosta dal contorno morbido e sempre diverso, niente celle ne' righe
	vec2 w = vec2(fbm2(p * 0.3 + vec2(t * 0.02, 0.0)), fbm2(p * 0.3 + vec2(4.7, 1.9) - vec2(0.0, t * 0.02))) - 0.5;
	vec2 q = p * placche + w * 1.6;
	float n = fbm(q * 0.9 + vec2(t * 0.012, 0.0));
	float soglia = 0.56 + accesa * 0.2;                           // piu' alta = meno crosta
	float isola = smoothstep(soglia - 0.02, soglia + 0.1, n);     // 1 = crosta piena, 0 = lava fusa
	float contorno = 1.0 - smoothstep(0.0, 0.1, abs(n - soglia)); // il bordo della crosta e' incandescente
	float calda = fbm(p * 0.4 + vec2(t * 0.035, -t * 0.025));
	float pulsa = 0.9 + 0.1 * sin(t * 1.3 + calda * 8.0);
	float chiazza = fbm(p * 1.15 + vec2(t * 0.045, t * 0.03));
	float corrente = pow(1.0 - abs(fbm(p * 1.9 + vec2(-t * 0.05, t * 0.02) + 5.0) * 2.0 - 1.0), 5.0);
	float caldo = clamp(contorno * 0.8 + (chiazza - 0.5) * 1.2 + corrente * 0.55 * (1.0 - isola) + 0.12, 0.0, 1.0);
	vec3 fusa = mix(brace * 0.8, bianco, smoothstep(0.2, 0.95, caldo));
	// la crosta: a grana, con le crepe sottili che la attraversano e brillano
	float grana = fbm(q * 3.5);
	float crepe = pow(1.0 - abs(fbm(q * 1.6 + 11.0) * 2.0 - 1.0), 7.0);
	vec3 pelle = crosta * (0.6 + 0.8 * grana) + brace * (0.5 * contorno + 0.5 * crepe);
	float cr = isola;
	vec3 col = mix(fusa, pelle, cr);
	float dist = length(wpos.xz - w3d_player.xz);
	float lum = 1.0 - smoothstep(w3d_curve.y * 0.45, w3d_curve.z, dist);
	float floor_l = floor_min + (1.0 - floor_min) * lum;
	ALBEDO = col * 0.12 * floor_l;
	ROUGHNESS = 0.9;
	EMISSION = col * luce * pulsa * (0.58 + 0.27 * (1.0 - cr)) * max(lum, 0.3);
}
