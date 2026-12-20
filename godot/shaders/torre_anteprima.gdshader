shader_type spatial;
// Il campanile alto nell'editor e con F6 (torre_anteprima.gd): colori dei vertici e la stessa vetta che si dissolve
// del mondo (w3d.gdshader, torre_nube), in coordinate del modello.
render_mode cull_disabled, specular_disabled, diffuse_lambert;

uniform vec2 quote = vec2(25.0, 36.0);      // dove inizia e dove sparisce

varying vec3 lpos;

float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1.0, 0.0)), f.x), mix(h1(i + vec2(0.0, 1.0)), h1(i + vec2(1.0, 1.0)), f.x), f.y); }

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	float n = vn(vec2(lpos.x + lpos.z, lpos.y * 1.6) * 0.45 + vec2(TIME * 0.12, 0.0));
	if (smoothstep(quote.x, quote.y, lpos.y + (n - 0.5) * 9.0) > fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))))) {
		discard;
	}
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
}
