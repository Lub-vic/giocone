shader_type spatial;
// Pioggia, fumo, scintille e fasci di luce sul tavolo (VR): fanno le veci dei materiali semplici di Godot, che non si possono
// tagliare sul bordo. MESCOLA e i valori li mette vr_modo.gd copiandoli dal materiale vero.
render_mode unshaded, MESCOLA, cull_disabled, depth_draw_never, shadows_disabled;

global uniform vec4 w3d_tavolo;
global uniform float w3d_tavolo_alto;      // oltre questa quota gli effetti svaniscono: niente colonne fino al soffitto
uniform vec4 tinta : source_color = vec4(1.0);
uniform sampler2D tex : source_color, hint_default_white;
uniform bool usa_vertici = false;
uniform bool vertici_srgb = false;
uniform int gira = 0;            // 0 no, 1 verso chi guarda, 2 solo attorno alla verticale, 3 particelle
uniform bool tieni_scala = false;
uniform vec3 uv_scala = vec3(1.0);
uniform vec3 uv_sposta = vec3(0.0);

void vertex() {
	UV = UV * uv_scala.xy + uv_sposta.xy;
	if (gira > 0) {
		mat4 m;
		if (gira == 2) {
			m = mat4(vec4(normalize(cross(vec3(0.0, 1.0, 0.0), MAIN_CAM_INV_VIEW_MATRIX[2].xyz)), 0.0), vec4(0.0, 1.0, 0.0, 0.0),
				vec4(normalize(cross(MAIN_CAM_INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0), MODEL_MATRIX[3]);
		} else {
			m = mat4(MAIN_CAM_INV_VIEW_MATRIX[0], MAIN_CAM_INV_VIEW_MATRIX[1], MAIN_CAM_INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		}
		if (gira == 3) {
			float a = INSTANCE_CUSTOM.x;
			m = m * mat4(vec4(cos(a), -sin(a), 0.0, 0.0), vec4(sin(a), cos(a), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
		}
		if (tieni_scala || gira == 3) {
			m = m * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
				vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
		}
		MODELVIEW_MATRIX = VIEW_MATRIX * m;
	}
}

void fragment() {
	vec3 v = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (w3d_tavolo.z > 0.0 && (abs(v.x - w3d_tavolo.x) > w3d_tavolo.z || abs(v.z - w3d_tavolo.y) > w3d_tavolo.w)) {
		discard;
	}
	vec4 c = tinta * texture(tex, UV);
	if (usa_vertici) {
		c *= vertici_srgb ? vec4(pow(COLOR.rgb, vec3(2.2)), COLOR.a) : COLOR;
	}
	ALBEDO = c.rgb;
	ALPHA = c.a * (w3d_tavolo.z > 0.0 ? 1.0 - smoothstep(w3d_tavolo_alto - 7.0, w3d_tavolo_alto, v.y) : 1.0);
}
