shader_type canvas_item;
// Il vetro dello splash: i tre colori appena staccati, le righe dello schermo e, ogni tanto, uno strappo.
uniform float t = 0.0;
uniform float strappo = 0.0;
float h1(float x) { return fract(sin(x * 127.1) * 43758.5453); }
void fragment() {
	vec2 uv = UV;
	float passo = floor(t * 24.0);
	float riga = floor(uv.y * mix(9.0, 34.0, h1(passo)));
	uv.x += (h1(riga + passo * 7.3) - 0.5) * step(0.62, h1(riga * 3.1 + passo)) * strappo * 0.09;
	vec2 d = vec2((0.85 + 0.9 * abs(UV.x - 0.5) * 2.0 + strappo * 3.0) / 480.0, 0.0);
	vec3 pulito = texture(TEXTURE, uv).rgb;
	vec3 c = vec3(texture(TEXTURE, uv + d).r, pulito.g, texture(TEXTURE, uv - d).b);
	c = mix(max(c, pulito * 0.92), c, strappo);      // il cuore delle righe resta del suo colore, le frange stanno ai lati
	c *= 0.93 + 0.07 * step(0.5, fract(UV.y * 270.0));
	COLOR = vec4(c, 1.0);
}
