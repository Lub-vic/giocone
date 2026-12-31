shader_type canvas_item;
// Il cronosisma: un'onda che parte dal segno a terra. Dentro il fronte il tempo e' fermo e il colore se n'e' andato; sul bordo
// l'immagine trema come l'aria calda.

uniform sampler2D schermo : hint_screen_texture, filter_linear;
uniform vec2 centro = vec2(0.5);     // in frazioni di schermo
uniform float raggio = 0.0;          // in altezze di schermo
uniform float chiaro = 1.6;
uniform float spesso = 0.10;

void fragment() {
	vec2 forma = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec2 d = (SCREEN_UV - centro) * forma;
	float l = length(d);
	float dal_fronte = raggio - l;                         // > 0: l'onda e' gia' passata
	float bordo = exp(-pow(dal_fronte / spesso, 2.0)) * step(0.001, raggio);
	float scia = sin(dal_fronte * 60.0) * exp(-abs(dal_fronte - spesso) * 7.0) * step(0.0, dal_fronte);
	vec2 via = l > 0.0001 ? d / l / forma : vec2(0.0);
	vec3 c = texture(schermo, SCREEN_UV - via * (bordo * 0.030 + scia * 0.006)).rgb;
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 fermo = vec3(1.0 - exp(-g * chiaro * 1.35)) * vec3(0.95, 0.98, 1.04);      // schiarisce le ombre senza bruciare i chiari
	float dentro = smoothstep(-0.01, 0.03, dal_fronte) * step(0.001, raggio);
	vec3 col = mix(c, fermo, dentro);
	COLOR = vec4(col * (1.0 + bordo * 0.55), 1.0);
}
