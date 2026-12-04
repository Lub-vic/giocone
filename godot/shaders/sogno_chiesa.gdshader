shader_type spatial;
// La cappella del gioco nella ripresa del sogno: stessa geometria e stessi colori, con una luce della sera sua
// (non dipende dall'ora del gioco). Sulle pareti si leggono i corsi di pietra.
render_mode unshaded, cull_disabled, fog_disabled;

uniform vec3 tinta : source_color = vec3(1.0, 0.82, 0.8);
uniform float forza = 0.9;
uniform float corsi = 1.0;
uniform vec3 colore = vec3(1.0);      // il colore del pezzo (i pezzi fatti con le forme di Godot non hanno colori sui vertici)

varying vec3 quota;
varying vec4 vcol;

void vertex() {
	quota = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;      // i corsi di pietra non si stirano sui pezzi scalati
	vcol = COLOR;
}

void fragment() {
	vec3 fn = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(fn, VIEW) < 0.0) {
		fn = -fn;
	}
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(fn, 0.0)).xyz);
	vec3 col = vcol.rgb * colore;
	if (vcol.a < 0.5) {
		col *= 0.28;      // le finestre accese dei fianchi: qui appena un riflesso
	} else {
		float luce = 0.42 + 0.34 * max(dot(wn, normalize(vec3(0.35, 0.75, 0.55))), 0.0) + 0.16 * max(wn.y, 0.0);
		col *= tinta * luce * forza * 1.15;
		if (corsi > 0.5 && abs(wn.y) < 0.3) {
			float riga = floor(quota.y / 0.24);
			float lungo = (abs(wn.x) > abs(wn.z) ? quota.z : quota.x) + mod(riga, 2.0) * 0.28;
			float fuga = max(step(fract(quota.y / 0.24), 0.13), step(fract(lungo / 0.56), 0.05));
			col *= 1.0 - 0.34 * fuga;
			col *= 0.9 + 0.2 * fract(sin(dot(vec2(floor(lungo / 0.56), riga), vec2(12.9898, 78.233))) * 43758.5453);
		}
	}
	ALBEDO = col;
}
