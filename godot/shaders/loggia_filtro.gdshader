shader_type canvas_item;
// Filtro leggero su tutta la cutscene della Loggia: viraggio dei colori, contrasto, vignettatura e un'appena percettibile
// sbavatura dei bordi. Niente grana ne righe. "stanza" passa da 0 (notte del televisore, fredda) a 1 (stanza rossa, calda).

uniform sampler2D schermo : hint_screen_texture, filter_linear_mipmap;
uniform float stanza : hint_range(0.0, 1.0) = 0.0;
uniform float forza : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - 0.5;
	float r2 = dot(d, d);
	// sbavatura dei colori ai bordi, appena visibile
	vec2 sp = d * r2 * 0.012 * forza;
	vec3 c = vec3(texture(schermo, uv + sp).r, texture(schermo, uv).g, texture(schermo, uv - sp).b);
	// colori un po' spenti, contrasto piu' duro
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, mix(0.85, 0.95, stanza));
	c = (c - 0.5) * 1.1 + 0.5;
	// viraggio: azzurro-verde nella notte, rosso-ambra nella stanza
	vec3 freddo = vec3(0.92, 1.0, 1.08);
	vec3 caldo = vec3(1.06, 0.97, 0.94);
	c *= mix(freddo, caldo, stanza);
	// bordi scuri
	c *= 1.0 - smoothstep(0.18, 0.62, r2) * 0.55 * forza;
	COLOR = vec4(mix(texture(schermo, uv).rgb, c, forza), 1.0);
}
