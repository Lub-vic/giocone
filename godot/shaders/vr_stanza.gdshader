shader_type spatial;
// La stanza del tavolo (modalita' VR): colori nei vertici, trame dipinte del gioco, luci calcolate qui. Le ombre sono cotte nei
// vertici dal costruttore (vr_stanza_costruisci.gd): COLOR.a = quanto e' aperto il punto, CUSTOM0 e CUSTOM1 = quanto arriva di
// ognuna delle 8 luci. Non prende ne' da' luce al mondo in miniatura, e la nebbia del gioco non la tocca.
render_mode unshaded, fog_disabled, shadows_disabled;

#include "res://shaders/vr_buio.gdshaderinc"
global uniform vec4 vr_stanza;       // dove sta la stanza nel mondo (xyz) e quante unita' e' lungo un metro (w)
global uniform sampler2D w3d_trame : filter_linear_mipmap, repeat_enable;      // R pietra, G legno, B intonaco, A paglia
uniform int materia = 0;             // 0 liscio, 1 legno, 2 pietra, 3 intonaco, 4 stoffa
uniform float lucido = 0.0;          // riflesso delle luci: ottone, vetro, legno cerato
uniform float punta = 24.0;          // quanto e' stretto il riflesso
uniform float emette = 0.0;          // 1 = luce propria
uniform float trama = 0.9;
uniform vec4 luci[8];                // xyz in metri nella stanza, w = portata
uniform vec3 luci_col[8];
uniform vec3 ambiente = vec3(0.050, 0.052, 0.082);
uniform vec3 rimbalzo = vec3(0.040, 0.026, 0.018);      // dal basso torna il caldo del legno e del tappeto

varying vec3 pp;
varying vec3 nn;
varying vec4 v0;
varying vec4 v1;

void vertex() {
	pp = ((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - vr_stanza.xyz) / max(vr_stanza.w, 0.001);
	nn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	v0 = CUSTOM0;
	v1 = CUSTOM1;
}

float dipinto(vec2 uv) {
	vec4 a = texture(w3d_trame, uv);
	vec4 b = texture(w3d_trame, uv * 0.43 + vec2(0.37, 0.61));
	float x = materia == 1 ? a.g : (materia == 2 ? a.r : (materia == 3 ? a.b : a.a));
	float y = materia == 1 ? b.g : (materia == 2 ? b.r : (materia == 3 ? b.b : b.a));
	return max(x / 0.502, 0.05) * pow(max(y / 0.502, 0.05), 0.45);
}

void fragment() {
	float tieni = resta(pp);
	if (tieni < 0.004) {
		ALBEDO = vec3(0.0);
	} else {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	vec3 n = normalize(nn);
	float d = 1.0;
	if (materia > 0) {
		d = dipinto(UV);
		c *= mix(1.0, d, trama);
	}
	float ao = COLOR.a;
	vec3 occhio = normalize((CAMERA_POSITION_WORLD - vr_stanza.xyz) / max(vr_stanza.w, 0.001) - pp);
	vec3 l = (ambiente * (0.7 + 0.3 * n.y) + rimbalzo * (0.5 - 0.5 * n.y)) * ao;
	vec3 s = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		if (luci[i].w <= 0.0) {
			continue;
		}
		vec3 dl = luci[i].xyz - pp;
		float r = length(dl);
		float k = clamp(1.0 - r / luci[i].w, 0.0, 1.0);
		float vede = i < 4 ? v0[i] : v1[i - 4];
		if (k * vede <= 0.0) {
			continue;
		}
		dl /= max(r, 0.001);
		vec3 arriva = luci_col[i] * k * k * vede;
		l += arriva * (max(dot(n, dl), 0.0) * 0.92 + 0.08) * (0.45 + 0.55 * ao);
		if (lucido > 0.0) {
			s += arriva * pow(max(dot(n, normalize(dl + occhio)), 0.0), punta) * step(0.0, dot(n, dl));
		}
	}
	ALBEDO = mix(c * l + s * lucido * mix(vec3(0.5), c * 3.0, 0.6) * d, c * 1.3, emette) * tieni;
	}
}
