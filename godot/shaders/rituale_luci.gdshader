shader_type spatial;
// La scalata del campanile: colori nei vertici e una luce di luna propria, cosi' si legge bene a qualunque ora.
// I cubi accesi (alfa < 1) brillano. Per le figure: stesse correzioni di colore del materiale dei personaggi.
// Variante del rituale con LUCI VERE: la luce finta resta ma abbassata (luce_finta), sopra arrivano luna, fiamme e
// lampi del motore con le loro ombre. Stessi uniformi di campanile.gdshader.
render_mode cull_disabled, specular_disabled, ambient_light_disabled, diffuse_lambert;
uniform float luce_finta = 0.25;      // quanto resta della luce simulata (0 = solo luci vere)

uniform float gamma_in = 1.0;
uniform float forza = 1.0;
uniform float saturazione = 1.0;
uniform float trama = 0.0;            // quanto e' irregolare la superficie (0 = tinta piatta); la usa il rituale
uniform float quadretto = 0.062;      // lato di un punto della trama, in celle
// la superficie DIPINTA (assets/rituale, tools/trame_rituale.py): grigio 128 = colore intatto
uniform sampler2D pittura : filter_nearest_mipmap, repeat_enable;
uniform float pittura_forza = 0.0;
uniform float pittura_celle = 1.7;    // quanto e' grande, in celle, una ripetizione del disegno
uniform bool su_figura = false;       // per le figure snodate: il disegno segue la figura, non il singolo cubo
uniform vec3 origine = vec3(0.0);
varying vec3 punto_dipinto;
// la luce: di base quella della scalata. Il rituale la abbassa e accende il controluce
uniform float luce_base = 0.34;
uniform float luce_vista = 0.40;
uniform float luce_alto = 0.30;
uniform vec3 taglio_dir = vec3(0.0, 0.35, -1.0);      // da dove viene la luce di taglio (nel mondo)
uniform float taglio_forza = 0.0;
uniform vec3 taglio_colore : source_color = vec3(0.45, 0.7, 1.0);
uniform float lampo = 0.0;            // il fulmine: per un istante tutto si accende

varying vec4 vcol;
varying vec3 posto;                   // il punto sull'oggetto: la trama non scivola quando si muove

float caso3(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

void vertex() {
	vcol = COLOR;
	posto = VERTEX + vec3(float(INSTANCE_ID % 97) * 0.731);
	punto_dipinto = VERTEX;
}

void fragment() {
	vec3 fn = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(fn, VIEW) < 0.0) {
		fn = -fn;
	}
	NORMAL = fn;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(fn, 0.0)).xyz);
	// la luna di sbieco e un riflesso dal cielo; cio' che guarda in basso resta in ombra
	vec3 verso_vista = normalize((INV_VIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	float luce = luce_base + luce_vista * max(dot(wn, verso_vista), 0.0) + luce_alto * max(wn.y, 0.0) + 0.10 * max(dot(wn, normalize(vec3(-0.6, 0.5, -0.4))), 0.0);
	luce += lampo * (0.25 + 0.9 * max(dot(wn, normalize(vec3(-0.5, 0.8, 0.3))), 0.0));
	// il controluce prende i fianchi e le cime rivolti verso il chiarore, e un filo sui bordi di profilo
	vec3 da = normalize(taglio_dir);
	float di_taglio = max(dot(wn, da), 0.0) + 0.35 * pow(1.0 - clamp(dot(wn, verso_vista), 0.0, 1.0), 2.0) * step(-0.2, dot(wn, da));
	vec3 col = pow(vcol.rgb, vec3(gamma_in));
	float grigio = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(vec3(grigio), col, saturazione) * forza;
	if (vcol.a < 0.99) {
		ALBEDO = vec3(0.0);
		EMISSION = col * (1.0 + (1.0 - vcol.a) * 1.6);
	} else {
		// il mezzo punto di scarto evita che le facce piatte cadano proprio sul confine fra due quadretti
		float fine = caso3(floor(posto / quadretto + 0.5137));
		float grosso = caso3(floor(posto / (quadretto * 4.3) + 0.2719) + vec3(19.0));
		float enorme = caso3(floor(posto / (quadretto * 13.0) + 0.8123) + vec3(41.0));
		float k = 1.0 + trama * ((fine - 0.5) * 0.9 + (grosso - 0.5) * 0.85 + (enorme - 0.5) * 0.45);
		k *= 1.0 - trama * 1.1 * step(0.9, grosso * 0.6 + fine * 0.4);      // le macchie scure
		if (pittura_forza > 0.0) {
			// per le figure serve il punto nel mondo, preso qui: nei vertici ogni cubo non sa dove sta dentro la figura
			vec3 pd = su_figura ? (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz - origine : punto_dipinto;
			// il disegno si stende sulla faccia dal lato in cui guarda; sulle pareti le colature scendono
			vec3 n = abs(normalize(cross(dFdx(pd), dFdy(pd))));
			vec2 uv = (n.y > n.x && n.y > n.z) ? pd.xz : (n.x > n.z ? vec2(pd.z, -pd.y) : vec2(pd.x, -pd.y));
			uv /= pittura_celle;
			float a = texture(pittura, uv).r / 0.502;
			float b = texture(pittura, uv * 0.43 + vec2(0.37, 0.61)).r / 0.502;      // una seconda mano, piu' larga: non si ripete uguale
			k *= pow(max(a, 0.05), 2.4 * pittura_forza) * pow(max(b, 0.05), 1.3 * pittura_forza);
			col = mix(col, col * vec3(0.9, 0.98, 0.8), clamp((1.0 - b) * 2.2, 0.0, 1.0) * pittura_forza);      // lo sporco verdastro
		}
		ALBEDO = col * k;
		EMISSION = col * (vec3(luce) + taglio_colore * di_taglio * taglio_forza) * k * luce_finta;
	}
}

void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
}
