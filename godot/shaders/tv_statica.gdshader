shader_type spatial;
render_mode unshaded, cull_disabled;
// Lo schermo del televisore a tubo (cutscene della Loggia): neve, righe che scorrono e un respiro lento.
// "lampo" porta tutto al bianco (l'ultimo istante prima della stanza rossa), "spento" lo smorza.

uniform float tempo = 0.0;
uniform float gonfio : hint_range(0.0, 1.0) = 0.0;      // il vetro si gonfia come un polmone
uniform float lampo : hint_range(0.0, 1.0) = 0.0;
uniform float spento : hint_range(0.0, 1.0) = 0.0;
uniform vec3 tinta : source_color = vec3(0.55, 0.75, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	vec2 d = UV - 0.5;
	VERTEX.z += gonfio * 0.16 * max(0.0, 1.0 - dot(d, d) * 3.2);
}

void fragment() {
	vec2 uv = UV;
	float scatto = floor(tempo * 24.0);
	// fascia chiara che scende
	float banda = smoothstep(0.0, 0.25, fract(uv.y * 0.6 - tempo * 0.35)) * 0.35;
	float neve = hash(floor(uv * vec2(90.0, 70.0)) + scatto);
	float righe = 0.82 + 0.18 * sin(uv.y * 240.0);
	float respiro = 0.78 + 0.22 * sin(tempo * 2.6);
	vec3 c = tinta * (neve * 0.85 + banda) * righe * respiro;
	// bordi del tubo piu' scuri
	vec2 d = abs(uv - 0.5) * 2.0;
	c *= 1.0 - smoothstep(0.7, 1.15, max(d.x, d.y) + 0.25 * (d.x * d.y));
	c = mix(c, vec3(1.0), lampo);
	c *= 1.0 - spento;
	ALBEDO = c;
}
