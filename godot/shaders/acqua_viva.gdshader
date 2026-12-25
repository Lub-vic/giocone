shader_type spatial;
// L'acqua che scorre (acqua_viva.gd): nastri rivolti alla camera per i getti, gocce allungate, cerchi a terra.
// UV.x = di traverso (-1..1); UV.y = istante in cui quell'acqua e' uscita: le venature cadono insieme al getto.
// UV2.x = 0 getto, 1 goccia, 2 cerchio; UV2.y = seme. COLOR.r = quanto si e' sfilacciata, COLOR.a = opacita'.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 fondo : source_color = vec3(0.15, 0.20, 0.25);
uniform vec3 luce : source_color = vec3(0.52, 0.61, 0.67);

float h(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float n(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float seme = UV2.y * 31.7;
	float lit;
	float a;
	if (UV2.x < 0.5) {
		float rotta = COLOR.r;
		float fili = n(vec2(UV.x * 2.6 + seme, UV.y * 5.0));
		float bordo = 1.0 - rotta * 0.8 * n(vec2(UV.x * 0.7 + seme + 9.0, UV.y * 17.0));
		if (abs(UV.x) > bordo || n(vec2(UV.x * 1.8 + seme + 4.0, UV.y * 13.0)) < rotta * 0.62) {
			discard;
		}
		// un cilindro d'acqua: scuro dove si guarda attraverso, chiaro sul filo dalla parte della luna
		float filo = smoothstep(0.28, 0.0, abs(UV.x + 0.5)) * smoothstep(0.25, 0.6, n(vec2(seme, UV.y * 9.0)));
		lit = clamp(0.75 * filo + 0.6 * smoothstep(0.55, 0.9, fili) + 0.18 * rotta, 0.0, 1.0);
		a = mix(0.45, 0.78, lit);
	} else if (UV2.x < 1.5) {
		float d = length(UV);
		if (d > 1.0) {
			discard;
		}
		lit = 0.35 + 0.6 * smoothstep(0.75, 0.1, length(UV - vec2(-0.3, 0.25)));
		a = 0.75;
	} else {
		float d = length(UV);
		float anello = smoothstep(0.62, 0.82, d) * smoothstep(1.0, 0.88, d);
		float rotto = smoothstep(0.25, 0.6, n(UV * 3.0 + seme));
		lit = 0.65;
		a = anello * rotto * 0.7 + smoothstep(1.0, 0.2, d) * 0.12;
	}
	ALBEDO = mix(fondo, luce, lit);
	ALPHA = a * COLOR.a;
}
