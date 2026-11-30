shader_type canvas_item;
// La ripresa disturbata dei messaggi nel sonno: nastro amatoriale guardato su uno schermo.
uniform sampler2D schermo : hint_screen_texture, repeat_disable, filter_linear;
uniform float tempo = 0.0;
uniform float disturbo = 0.4;    // grana, righe, colori sfalsati
uniform float sfocatura = 2.0;   // in punti di uno schermo alto 720
uniform float velo = 0.0;        // neve che copre l'immagine (1 = non si vede niente)
uniform float buio = 0.0;
uniform float strappo = 0.0;     // fasce che scivolano di lato

float caso(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

vec3 vedi(vec2 uv, float r, vec2 px) {
	vec3 c = texture(schermo, uv).rgb * 2.0;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.785398;
		c += texture(schermo, uv + vec2(cos(a), sin(a)) * r * px).rgb;
		c += texture(schermo, uv + vec2(cos(a + 0.39), sin(a + 0.39)) * r * 2.1 * px).rgb * 0.5;
	}
	return c / 14.0;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = SCREEN_PIXEL_SIZE * (1.0 / SCREEN_PIXEL_SIZE.y) / 720.0;
	float passo = floor(tempo * 24.0);
	// tremolio delle righe e fasce strappate
	float riga = floor(uv.y * 240.0);
	uv.x += (caso(vec2(riga, passo)) - 0.5) * 0.004 * disturbo;
	float fascia = floor(uv.y * 14.0 + caso(vec2(passo, 3.0)) * 5.0);
	if (caso(vec2(fascia, floor(tempo * 9.0))) > 1.0 - 0.3 * strappo) {
		uv.x += (caso(vec2(fascia, passo)) - 0.5) * 0.14 * strappo;
	}
	// la banda di scorrimento che risale lo schermo
	float banda = smoothstep(0.09, 0.0, abs(fract(uv.y + tempo * 0.17) - 0.5));
	uv.x += banda * 0.012 * disturbo * sin(uv.y * 190.0);
	// colori sfalsati
	float sf = 0.0018 + 0.004 * disturbo * caso(vec2(passo, 7.0));
	vec3 c;
	c.r = vedi(uv + vec2(sf, 0.0), sfocatura, px).r;
	c.g = vedi(uv, sfocatura, px).g;
	c.b = vedi(uv - vec2(sf, 0.0), sfocatura, px).b;
	// colori slavati e freddi, neri sollevati: pellicola riversata e poi ripresa da uno schermo
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(vec3(l), c, 0.88);
	c = c * vec3(0.95, 0.99, 1.07) + vec3(0.008, 0.008, 0.017);
	// grana e righe
	float g = caso(floor(UV * vec2(640.0, 360.0)) + vec2(passo * 13.0, passo * 7.0));
	c += (g - 0.5) * (0.07 + 0.2 * disturbo);
	c *= 0.9 + 0.1 * sin(UV.y * 360.0 * 6.28318);
	c *= 0.95 + 0.05 * sin(UV.x * 640.0 * 3.14159);     // la trama dello schermo
	c += banda * 0.08 * disturbo;
	c *= 0.93 + 0.07 * caso(vec2(passo, 11.0));           // la luminosita' non sta ferma
	// la neve che copre tutto
	float neve = caso(floor(UV * vec2(320.0, 180.0)) + vec2(passo * 5.0, passo * 11.0));
	float tira = caso(vec2(floor(UV.y * 90.0), passo));
	c = mix(c, vec3(neve * 0.55 + tira * 0.12) * vec3(0.85, 0.92, 1.05), velo);
	// bordi bui
	vec2 d = UV - 0.5;
	c *= 1.0 - smoothstep(0.28, 0.82, length(d * vec2(1.0, 1.15))) * 0.85;
	c *= 1.0 - buio;
	// la sottile fascia nera in alto della ripresa
	if (UV.y < 0.015) {
		c = vec3(0.0);
	}
	COLOR = vec4(c, 1.0);
}
