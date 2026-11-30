shader_type spatial;
// Un banco di fumo (o di nebbia, o una nuvola): una trama che si arriccia e scorre su un piano rivolto alla camera,
// sfumata ai bordi e dove tocca terra e rocce, cosi' non si vede il taglio del piano.
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled, blend_mix;

uniform vec3 colore : source_color = vec3(0.3, 0.45, 0.62);
uniform vec3 colore_ombra : source_color = vec3(0.08, 0.13, 0.22);
uniform float densita = 0.6;
uniform vec2 scala = vec2(2.2, 1.4);     // quante volute stanno nel banco
uniform vec2 vento = vec2(0.03, 0.008);
uniform float seme = 0.0;
uniform float morbido = 0.9;             // in celle: quanto si sfuma contro le superfici
uniform float tempo = 0.0;
uniform sampler2D profondita : hint_depth_texture, repeat_disable, filter_nearest;

float caso(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float rumore(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(caso(i), caso(i + vec2(1.0, 0.0)), f.x), mix(caso(i + vec2(0.0, 1.0)), caso(i + vec2(1.0, 1.0)), f.x), f.y);
}

float volute(vec2 p) {
	float v = 0.0;
	float a = 0.55;
	for (int i = 0; i < 5; i++) {
		v += a * rumore(p);
		p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p;
		a *= 0.5;
	}
	return v / 1.066;
}

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV * scala + vec2(seme * 7.31, seme * 3.77);
	// la trama si piega su se stessa: volute che si arricciano, non macchie tonde
	vec2 piega = vec2(volute(p + vento * tempo), volute(p + vec2(5.2, 1.3) - vento.yx * tempo * 1.4));
	float n = volute(p + piega * 1.9 + vento * tempo * 0.6);
	vec2 q = (UV - 0.5) * 2.0;
	float bordo = 1.0 - smoothstep(0.25, 1.0, length(q) + (0.5 - piega.x) * 0.7);
	bordo *= (1.0 - smoothstep(0.55, 0.98, abs(q.x))) * (1.0 - smoothstep(0.35, 0.97, abs(q.y)));      // mai un taglio dritto
	float a = smoothstep(0.32, 0.74, n) * bordo;
	float d = textureLod(profondita, SCREEN_UV, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 vista = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, d) * 2.0 - 1.0, 1.0);
#else
	vec4 vista = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
#endif
	float dietro = -vista.z / vista.w;
	a *= clamp((dietro + VERTEX.z) / morbido, 0.0, 1.0);
	a *= smoothstep(0.35, 1.8, -VERTEX.z);      // niente muro davanti all'obiettivo
	ALBEDO = mix(colore_ombra, colore, clamp(smoothstep(0.35, 0.85, piega.y * 0.6 + n * 0.6) + (0.5 - UV.y) * 0.45, 0.0, 1.0));
	ALPHA = clamp(a * densita, 0.0, 1.0);
}
