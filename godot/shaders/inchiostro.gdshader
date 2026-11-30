shader_type canvas_item;
// Filtro a inchiostro per il rituale: contorni scuri come nella vista dall'alto, un po' meno colori, ombre fredde.
// Niente grana, niente fumo finto, niente retinatura. Va sotto i sottotitoli, che restano nitidi.
uniform sampler2D schermo : hint_screen_texture, repeat_disable, filter_linear;
uniform float righe = 405.0;        // quante righe di punti ha l'immagine
uniform float contorno = 0.72;
uniform float colori = 30.0;

float luma(vec3 c) {
	return dot(c, vec3(0.3, 0.59, 0.11));
}

void fragment() {
	float aspetto = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 griglia = vec2(floor(righe * aspetto), righe);
	vec2 uv = (floor(SCREEN_UV * griglia) + 0.5) / griglia;
	vec2 passo = 1.0 / griglia;
	vec3 c = texture(schermo, uv).rgb;
	float l = luma(c);
	// il contorno: il punto che sta sul lato SCURO di un salto di luce si scurisce ancora (linea sottile, una sola)
	float salto = 0.0;
	salto = max(salto, luma(texture(schermo, uv + vec2(passo.x, 0.0)).rgb) - l);
	salto = max(salto, luma(texture(schermo, uv - vec2(passo.x, 0.0)).rgb) - l);
	salto = max(salto, luma(texture(schermo, uv + vec2(0.0, passo.y)).rgb) - l);
	salto = max(salto, luma(texture(schermo, uv - vec2(0.0, passo.y)).rgb) - l);
	c *= 1.0 - smoothstep(0.11, 0.34, salto / (l + 0.16)) * contorno;
	float ll = luma(c);
	c = mix(vec3(ll), c, 0.9);
	c *= mix(vec3(0.9, 0.96, 1.1), vec3(1.04, 0.99, 0.93), smoothstep(0.08, 0.55, ll));
	vec2 q = SCREEN_UV - 0.5;
	c *= 1.0 - smoothstep(0.32, 0.82, length(q * vec2(0.95, 1.05))) * 0.6;
	c = floor(c * colori + 0.5) / colori;
	COLOR = vec4(c, 1.0);
}
