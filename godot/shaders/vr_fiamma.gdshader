shader_type spatial;
// Fiamme della stanza VR: poche facce, che ondeggiano. UV.y = quanto si e' in alto (0 base ferma, 1 punta), UV.x = seme.
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
#include "res://shaders/vr_buio.gdshaderinc"
global uniform vec4 vr_stanza;
varying float su;
varying float tieni;

void vertex() {
	su = UV.y;
	tieni = resta(((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - vr_stanza.xyz) / max(vr_stanza.w, 0.001));
	float t = TIME * 5.0 + UV.x * 40.0;
	float h = UV2.x;      // altezza della fiamma: ondeggia in proporzione
	VERTEX.x += (sin(t) * 0.6 + sin(t * 2.3 + 1.0) * 0.4) * su * su * h * 0.16;
	VERTEX.z += (sin(t * 1.3 + 2.0) * 0.6 + sin(t * 2.9) * 0.4) * su * su * h * 0.16;
	VERTEX.y += sin(t * 1.9 + UV.x * 9.0) * su * h * 0.12;
}

void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = c * mix(1.9, 1.0, su) * tieni;
}
