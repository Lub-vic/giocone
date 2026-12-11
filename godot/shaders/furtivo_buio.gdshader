shader_type canvas_item;
// LA NOTTE SENZA LUNA della missione furtiva (furtivo.gd): si vede solo a pochi passi dall'eroe e dove c'e' una luce
// (le lanterne delle ronde). Col visore notturno il cerchio si allarga e tutto diventa verde, come nei visori veri,
// senza grana ne righe.

uniform sampler2D schermo : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec2 eroe = vec2(0.5, 0.5);       // dove sta l'eroe sullo schermo (UV)
uniform float aspetto = 1.7778;
uniform float raggio = 0.11;              // quanto si vede attorno, in altezze di schermo
uniform float visore = 0.0;               // 0 a occhio nudo, 1 col visore
uniform float raggio_visore = 0.42;
uniform float forza = 1.0;                // 0 spento (entrata e uscita sfumano)

void fragment() {
	vec3 c = textureLod(schermo, SCREEN_UV, 0.0).rgb;
	float r = length((SCREEN_UV - eroe) * vec2(aspetto, 1.0));
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	// a occhio nudo: un cerchio stretto, e le pozze di luce restano
	float vicino = 1.0 - smoothstep(raggio * 0.45, raggio, r);
	float luce = smoothstep(0.06, 0.2, l);
	vec3 nudo = mix(c * 0.045, c, max(vicino, luce));
	// col visore: luminosita' amplificata, un solo colore verde, il bordo della lente si spegne piano
	float amp = clamp(pow(l * 5.5, 0.75), 0.0, 1.0);
	vec3 verde = mix(vec3(0.01, 0.05, 0.02), vec3(0.55, 1.0, 0.5), amp);
	verde = mix(verde, vec3(0.85, 1.0, 0.8), smoothstep(0.55, 0.95, l));      // le lanterne abbagliano
	float lente = 1.0 - smoothstep(raggio_visore * 0.7, raggio_visore, r);
	vec3 vis = mix(c * 0.03 + vec3(0.0, 0.012, 0.004), verde, lente);
	vec3 col = mix(nudo, vis, visore);
	COLOR = vec4(mix(c, col, forza), 1.0);
}
