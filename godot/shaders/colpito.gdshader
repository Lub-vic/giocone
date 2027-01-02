shader_type spatial;
// Il lampo chiaro di chi viene colpito (w3d_skin._flash). Sta un soffio davanti alla figura, lungo la linea dell'occhio: stando
// esattamente sulla stessa superficie le due si mescolavano e il colpito diventava zebrato.
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 tinta : source_color = vec4(0.7, 0.62, 0.58, 0.4);

void vertex() {
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (PROJECTION_MATRIX[3][3] > 0.5) {
		v.z += 0.06;
	} else {
		v *= 0.994;
	}
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
}

void fragment() {
	ALBEDO = tinta.rgb;
	ALPHA = tinta.a;
}
