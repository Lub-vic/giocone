shader_type spatial;
// Aria illuminata nella stanza VR: aloni attorno alle fiamme (tipo 0, sempre rivolti a chi guarda) e fasci di luna dalla
// vetrata (tipo 1, lastre ferme). Si sommano, senza coprire.
render_mode unshaded, blend_add, fog_disabled, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/vr_buio.gdshaderinc"
global uniform vec4 vr_stanza;
varying float tieni;
uniform int tipo = 0;
uniform vec3 tinta : source_color = vec3(1.0, 0.6, 0.3);
uniform float forza = 0.3;

void vertex() {
	tieni = resta((MODEL_MATRIX[3].xyz - vr_stanza.xyz) / max(vr_stanza.w, 0.001));
	if (tipo == 0) {
		mat4 m = mat4(MAIN_CAM_INV_VIEW_MATRIX[0], MAIN_CAM_INV_VIEW_MATRIX[1], MAIN_CAM_INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		float s = length(MODEL_MATRIX[0].xyz) * (1.0 + 0.04 * sin(TIME * 7.0 + MODEL_MATRIX[3].x));
		MODELVIEW_MATRIX = VIEW_MATRIX * m * mat4(vec4(s, 0, 0, 0), vec4(0, s, 0, 0), vec4(0, 0, s, 0), vec4(0, 0, 0, 1));
	}
}

void fragment() {
	float a;
	if (tipo == 0) {
		float r = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0);
		a = r * r * (0.5 + 0.5 * r);
	} else {
		a = smoothstep(0.0, 0.3, UV.x) * smoothstep(1.0, 0.7, UV.x) * pow(1.0 - UV.y, 1.3) * smoothstep(0.0, 0.06, UV.y);
		a *= 0.85 + 0.15 * sin(UV.x * 23.0 + TIME * 0.35);
	}
	ALBEDO = tinta * forza * a * tieni;
}
