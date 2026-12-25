shader_type canvas_item;
// Lo scontro col Casellante: il mondo in bianco e nero, resta solo un poco di magenta dove qualcosa e' acceso (neon, segnale).

uniform sampler2D schermo : hint_screen_texture, filter_linear;
uniform float bn = 1.0;             // 0 = colori pieni, 1 = bianco e nero
uniform float colore = 0.75;        // quanto resta del magenta acceso
uniform float verde = 0.0;            // 1 = passa anche il verde acceso (il semaforo, quando il Casellante muore)
uniform float chiaro = 1.25;
uniform float contrasto = 1.15;

void fragment() {
	vec3 c = texture(schermo, SCREEN_UV).rgb;
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 grigio = vec3(clamp((g * chiaro - 0.5) * contrasto + 0.5, 0.0, 1.0));
	// solo il magenta acceso: rosso e blu insieme, col verde molto piu' basso
	float acceso = smoothstep(0.5, 0.75, min(c.r, c.b)) * smoothstep(0.18, 0.42, min(c.r, c.b) - c.g);
	acceso = max(acceso, verde * smoothstep(0.45, 0.7, c.g) * smoothstep(0.16, 0.4, c.g - max(c.r, c.b)));
	vec3 con_neon = mix(grigio, c, acceso * colore);
	COLOR = vec4(mix(c, con_neon, bn), 1.0);
}
