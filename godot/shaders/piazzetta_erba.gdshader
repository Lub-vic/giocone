shader_type spatial;
// Fili d'erba veri: ondeggiano col vento e si piegano dove passa Kilgore.
render_mode cull_disabled, diffuse_burley, specular_disabled;
uniform vec3 passo = vec3(0.0, -99.0, 0.0);
varying float su;
varying vec3 tin;
void vertex() {
	su = UV.y;
	tin = INSTANCE_CUSTOM.rgb;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 base = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float k = su * su;
	float raf = 0.5 + 0.5 * sin(TIME * 0.8 - base.x * 0.35 + base.z * 0.2);
	w.x += (sin(TIME * 2.4 + base.x * 1.3 + base.z) * 0.05 + raf * 0.13) * k;
	w.z += cos(TIME * 1.9 + base.z * 1.7) * 0.05 * k;
	vec2 d = base.xz - passo.xz;
	float q = smoothstep(0.95, 0.15, length(d));
	w.xz += normalize(d + 0.001) * q * 0.32 * k;
	w.y -= q * 0.20 * k;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(normalize(NORMAL * 0.5 + vec3(0.0, 0.9, 0.0)), 0.0)).xyz);
}
void fragment() {
	ALBEDO = tin * mix(0.35, 1.25, floor(su * 4.0 + 0.5) / 4.0);
	ROUGHNESS = 0.9;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz + NORMAL * 0.25 * (FRONT_FACING ? 1.0 : -1.0));
	BACKLIGHT = tin * 0.5;
}
