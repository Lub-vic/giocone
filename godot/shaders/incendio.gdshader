shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix, world_vertex_coords;
// Le fiamme delle cose che bruciano (scripts/incendio.gd): lingue a spigolo che nascono dalla superficie dell'oggetto e salgono
// col fuoco, piu' il fumo. UV: x = fumo (1) o fiamma (0), y = quota dentro la lingua. COLOR: r fase, g quota del piede (0..1), ba lato del ciuffo

global uniform vec3 w3d_player;
global uniform sampler2D w3d_elev : filter_linear;
global uniform vec4 w3d_elev_info;
global uniform vec4 vento;      // scripts/vento.gd: verso, forza (0 al chiuso)
uniform float forza = 0.0;      // 0..1 : quanto e' preso
uniform float curve = 0.017;
varying float a;
varying float fumo;
varying float fase;
varying float viva;

float elev(vec2 p) {
	if (w3d_elev_info.z <= 0.0) { return 0.0; }
	return textureLod(w3d_elev, clamp(p * w3d_elev_info.xy, vec2(0.0), vec2(1.0)), 0.0).r * w3d_elev_info.z;
}

void vertex() {
	a = UV.y;
	fumo = UV.x;
	fase = COLOR.r;
	vec3 piede = CUSTOM0.xyz + NODE_POSITION_WORLD;
	vec3 v = VERTEX - piede;
	viva = smoothstep(COLOR.g * 0.75, COLOR.g * 0.75 + 0.25, forza);      // il fuoco sale: prima le lingue basse, poi quelle in cima
	float t = floor(TIME * 12.0) / 12.0;      // a scatti, come il tremolio da disegno
	if (fumo > 0.5) {
		float c = fract(TIME * 0.22 + fase);
		v *= (0.35 + 1.5 * c) * viva;
		v += vec3(0.12 * sin(TIME + fase * 9.0), 0.5 + 3.4 * c, 0.0);
		v.xz += vento.xy * vento.z * 1.15 * c * (0.5 + 0.7 * c);      // salendo prende sempre piu' vento
		a = c;
	} else {
		float gi = t * 6.0 + fase * 40.0;
		float alt = 0.62 + 0.30 * sin(gi) + 0.22 * sin(gi * 2.3 + 1.0);
		v.y *= alt * viva;
		v.xz *= (0.55 + 0.45 * viva) * viva;
		v.x += (sin(gi * 1.3 + a * 4.0) * 0.13) * a * a;
		v.xz += vento.xy * vento.z * 0.26 * viva * a * a;      // piegate dal vento
		v.z += cos(gi * 1.1 + a * 3.0) * 0.11 * a * a;
	}
	piede.y += elev(piede.xz);
	VERTEX = piede + v;
	VERTEX += normalize(CAMERA_POSITION_WORLD - VERTEX) * (fumo > 0.5 ? 0.6 : 0.30);      // le lingue avvolgono l'oggetto, non ci finiscono dentro
	float d = length(VERTEX.xz - w3d_player.xz);
	VERTEX.y -= curve * d * d;
}

void fragment() {
	if (fumo > 0.5) {
		ALBEDO = mix(vec3(0.075, 0.050, 0.040), vec3(0.030, 0.030, 0.034), smoothstep(0.0, 0.35, a));
		ALPHA = 0.42 * viva * smoothstep(0.0, 0.12, a) * (1.0 - smoothstep(0.45, 1.0, a));
	} else {
		float l = floor(clamp(a + (fase - 0.5) * 0.25, 0.0, 1.0) * 5.0) / 5.0;      // fuoco sporco: cuore giallo spento, corpo arancio, punte rosso scuro
		vec3 c = mix(vec3(0.92, 0.44, 0.075), vec3(0.62, 0.145, 0.016), smoothstep(0.0, 0.40, l));
		c = mix(c, vec3(0.20, 0.022, 0.008), smoothstep(0.45, 0.95, l));
		ALBEDO = c;
		ALPHA = viva < 0.02 ? 0.0 : mix(0.95, 0.55, l);
	}
}
