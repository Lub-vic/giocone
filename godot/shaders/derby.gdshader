shader_type spatial;
// Il derby del Casellante: colori nei vertici, facce piatte, luce fissa (non dipende dall'ora del giorno). Alpha < 1 nei
// vertici = acceso. Sull'asfalto (suolo = 1) si vedono le pozze dei lampioni e i fari dell'auto di Kilgore.
render_mode unshaded, cull_disabled;

uniform float forza = 1.0;
uniform float suolo = 0.0;
uniform vec2 centro;
uniform float raggio = 32.0;
uniform vec4 faro;              // xy = muso, zw = verso (zero = spento)
varying vec4 vcol;
varying vec3 wpos;

void vertex() {
	vcol = COLOR;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(cross(dFdx(wpos), dFdy(wpos)));
	vec3 v = normalize(CAMERA_POSITION_WORLD - wpos);
	if (dot(n, v) < 0.0) {
		n = -n;
	}
	float luce = 0.42 + 0.75 * max(dot(n, normalize(vec3(-0.5, 0.8, 0.45))), 0.0) + 0.2 * max(dot(n, normalize(vec3(0.8, 0.2, -0.3))), 0.0);
	if (suolo > 0.5) {
		vec2 q = wpos.xz - centro;
		float r = length(q) / raggio;
		luce = 0.8 + 0.7 * smoothstep(0.55, 0.95, r) * pow(0.5 + 0.5 * cos(atan(q.x, q.y) * 8.0), 2.0);
		if (dot(faro.zw, faro.zw) > 0.5) {
			vec2 d = wpos.xz - faro.xy;
			float a = dot(d, faro.zw);
			float l = abs(dot(d, vec2(-faro.w, faro.z)));
			luce += 1.5 * smoothstep(0.0, 1.0, a) * (1.0 - smoothstep(4.0, 13.0, a)) * (1.0 - smoothstep(0.5, 1.0, l / (1.0 + a * 0.42)));
		}
	}
	vec3 c = pow(vcol.rgb, vec3(2.2));      // i colori dei vertici sono sRGB
	ALBEDO = vcol.a < 0.99 ? c : c * luce * forza;
}
