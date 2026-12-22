shader_type canvas_item;
// Tilt-shift: fascia nitida al centro (dove sta l'eroe), sfocatura che cresce verso il bordo alto e basso, colori un po' piu' vivi
// come nei modellini. Legge cio' che e' gia' disegnato (mondo + filtro finale); l'interfaccia sta sopra e non viene toccata.
uniform sampler2D scr : hint_screen_texture, filter_linear, repeat_disable;
uniform float amount = 1.0;      // 0..1
uniform float raggio = 6.0;      // sfocatura massima in punti di una schermata alta 810
uniform float centro = 0.5;
uniform float banda = 0.2;       // mezza altezza della fascia nitida

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 c = texture(scr, uv).rgb;
	float k = smoothstep(banda, banda + 0.3, abs(uv.y - centro)) * amount;
	if (k > 0.002) {
		float r = k * raggio / (810.0 * SCREEN_PIXEL_SIZE.y);
		vec3 s = c;
		float tot = 1.0;
		for (int i = 1; i < 20; i++) {
			float a = float(i) * 2.399963;
			float d = sqrt(float(i) / 20.0);
			vec2 o = vec2(cos(a), sin(a)) * d * r * SCREEN_PIXEL_SIZE;
			s += texture(scr, uv + o).rgb;
			tot += 1.0;
		}
		c = s / tot;
	}
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, 1.0 + 0.3 * amount);
	COLOR = vec4(c, 1.0);
}
