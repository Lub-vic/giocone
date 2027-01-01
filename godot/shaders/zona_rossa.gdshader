shader_type spatial;
// L'avviso a terra degli attacchi della Cosa: disco (colpo localizzato) o lunga scia (tentacolo) rossi, che si
// riempiono fino al momento del colpo. UV.x = lungo (0 da dove parte), UV.y = di traverso (-1..1); nel disco UV e' il
// punto rispetto al centro (-1..1).
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, world_vertex_coords;

uniform int scia = 0;
uniform float avanti = 0.0;      // 0..1 quanto manca: 1 = colpisce
uniform vec3 acceso = vec3(0.55, 0.0, 0.0);      // il Casellante lo vuole magenta: e' l'unico colore che resta nel suo bianco e nero
uniform float colpo = 0.0;       // 0..1 appena colpito: lampo, poi svanisce

// Sta sul terreno a ogni fotogramma: quota e curvatura si calcolano qui, da dov'e' Kilgore ADESSO. Cotte nella forma quando la
// zona nasceva, bastava spostarsi e meta' finiva sotto terra
global uniform vec3 w3d_player;
global uniform vec3 w3d_curve;       // x = curvatura, y = inizio bolla, z = fine bolla
global uniform sampler2D w3d_elev : filter_linear;
global uniform vec4 w3d_elev_info;
uniform bool segue = false;

void vertex() {
	if (segue) {
		if (w3d_elev_info.z > 0.0) {
			VERTEX.y += textureLod(w3d_elev, clamp(VERTEX.xz * w3d_elev_info.xy, vec2(0.0), vec2(1.0)), 0.0).r * w3d_elev_info.z;
		}
		float dist = length(VERTEX.xz - w3d_player.xz);
		VERTEX.y -= w3d_curve.x * dist * dist + smoothstep(w3d_curve.y, w3d_curve.z, dist) * 18.0;
		VERTEX += normalize(CAMERA_POSITION_WORLD - VERTEX) * 0.35;      // verso la camera lungo lo sguardo: a schermo non si sposta, ma zolle e dossi non la bucano
	}
}

void fragment() {
	float fuori = scia == 1 ? abs(UV.y) : length(UV);
	float lungo = scia == 1 ? UV.x : length(UV);
	if (scia == 0 && fuori > 1.0) {
		discard;
	}
	float bordo = smoothstep(0.82, 0.93, fuori);
	if (scia == 1) {
		bordo = max(bordo, step(0.985, UV.x));
	}
	float pieno = step(lungo, avanti);
	float battito = 0.85 + 0.15 * sin(TIME * (6.0 + 14.0 * avanti));
	vec3 col = mix(acceso * 0.4, acceso, max(bordo, pieno));
	float a = (0.22 + 0.33 * pieno + 0.6 * bordo) * battito;
	col = mix(col, acceso * 1.45, colpo);
	a = mix(a, 0.85, colpo) * (1.0 - smoothstep(0.5, 1.0, colpo));
	ALBEDO = col;
	ALPHA = a;
}
