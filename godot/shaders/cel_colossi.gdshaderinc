// Cell shading dei boss colossali (prova, spento di base). Le fasce le fanno le luci vere della scena (lava, luna, bracieri),
// su tinte piatte e sulle masse grandi (normali lisciate da cel_colossi.gd), non faccetta per faccetta.
global uniform float cel_colossi;

// i dettagli dipinti nei vertici (pieghe, crepe, facce) restano, anzi si incidono: scuri piu' scuri, chiari piu' chiari
vec3 cel_tinta(vec3 c, float perno) {
	float l = max(dot(c, vec3(0.3, 0.59, 0.11)), 0.0005);
	return c * clamp(pow(l / perno, 0.45), 0.35, 1.7);
}

// tre toni netti e lontani fra loro: ombra profonda, mezzo tono, luce piena
float cel_banda(float l) {
	return step(-0.05, l) * 0.15 + step(0.20, l) * 0.50 + step(0.58, l) * 0.75;
}

// le masse grandi decidono l'ombra, le faccette la incidono
vec3 cel_normale(vec3 liscia, vec3 faccia) {
	return normalize(mix(liscia, faccia, 0.5));
}
