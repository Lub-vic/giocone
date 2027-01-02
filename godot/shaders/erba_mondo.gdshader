shader_type spatial;
// L'ERBA VERA del mondo aperto (grafica nuova, scripts/materia.gd). Nessun lavoro del processore: un tappeto di ciuffi segue
// l'eroe a passi di griglia; dove crescono lo decidono qui le stesse mappe del suolo (strade, acqua, verde, bioma).
render_mode cull_disabled, world_vertex_coords, specular_disabled, diffuse_lambert, shadows_disabled;

#include "materia.gdshaderinc"

global uniform vec4 w3d_squarcio;
global uniform vec4 w3d_squarcio_via;
global uniform vec3 w3d_player;
global uniform float w3d_sporco;      // 1 = prima persona
global uniform sampler2D w3d_elev : filter_linear;
global uniform vec4 w3d_elev_info;

uniform sampler2D gmap : filter_linear, repeat_disable;
uniform sampler2D nmap : filter_linear, repeat_disable, hint_default_black;
uniform vec2 gmap_inv = vec2(0.0005, 0.0007);
uniform sampler2D occupato : filter_nearest, repeat_disable, hint_default_black;      // celle con case e muri sopra: li' niente erba
uniform vec2 occ_da = vec2(0.0);
uniform vec3 piazza = vec3(0.0);
uniform vec3 calpestata = vec3(0.0);      // centro e raggio di un punto pestato (cutscene con la camera a terra)
uniform sampler2D tracce : filter_linear, repeat_enable, hint_default_transparent;      // i segni di chi e' passato (scripts/tracce.gd): G sangue, B piegata, A bruciata
uniform float tracce_lato = 40.0;
uniform float curve = 0.017;
uniform float neve = 0.0;
uniform ivec2 griglia = ivec2(140, 104);
uniform float passo = 0.32;

varying flat vec3 tin;
varying float su;

float elev(vec2 p) {
	return w3d_elev_info.z <= 0.0 ? 0.0 : textureLod(w3d_elev, clamp(p * w3d_elev_info.xy, vec2(0.0), vec2(1.0)), 0.0).r * w3d_elev_info.z;
}

void vertex() {
	ivec2 g = ivec2(INSTANCE_ID % griglia.x, INSTANCE_ID / griglia.x) - griglia / 2;
	vec2 cella = floor(w3d_player.xz / passo) + vec2(g);
	vec2 cs = mod(cella, 977.0);          // numeri piccoli: il caso resta caso anche lontano dall'origine
	float a = mt_h(cs + 3.1);
	float b = mt_h(cs + 17.7);
	float c = mt_h(cs + 41.3);
	vec2 p = (cella + 0.5 + (vec2(a, b) - 0.5) * 1.1) * passo;
	vec4 strada = textureLod(gmap, p * gmap_inv, 0.0);
	vec4 suolo = textureLod(nmap, p * gmap_inv, 0.0);
	float sd = (strada.r - 0.5) * 8.0;
	int bio = int(texelFetch(nmap, clamp(ivec2(floor(p)) * 2 + 1, ivec2(0), textureSize(nmap, 0) - 1), 0).a * 255.0 + 0.5);
	if (piazza.z > 0.0) {
		sd = min(sd, (length((p - piazza.xy) * vec2(1.0, 1.15)) - piazza.z) * 0.6 + 0.6);
	}
	float prato = smoothstep(0.0, 0.9, sd + (mt_vn(p * 1.3) - 0.5) * 0.8);
	float chiazza = smoothstep(0.30, 0.62, mt_vn(p * 0.42 + 9.0) * 0.65 + mt_vn(p * 1.5) * 0.35 + (suolo.g - 0.5) * 0.5);
	float quanta = prato * mix(0.16, 1.0, chiazza) + 0.02;
	if (strada.b > 0.40 || bio == 5) {
		quanta = 0.0;
	}
	vec2 oc = (floor(p) + 0.5 - occ_da) / vec2(textureSize(occupato, 0));
	if (all(greaterThan(oc, vec2(0.0))) && all(lessThan(oc, vec2(1.0))) && textureLod(occupato, oc, 0.0).r > 0.5) {
		quanta = 0.0;
	}
	quanta *= bio == 4 ? 0.35 : bio == 6 ? 0.10 : bio == 2 ? 1.25 : 1.0;
	float alta = bio == 2 ? 1.25 : bio == 3 ? 1.5 : bio == 4 ? 1.3 : 1.0;      // felci, giunchi, stoppie
	float gr = c < quanta ? (0.55 + 0.6 * a) * (0.6 + 0.5 * prato * chiazza) : 0.0;
	if (calpestata.z > 0.0) {
		gr *= mix(0.22, 1.0, smoothstep(0.65, 1.1, length(p - calpestata.xy) / calpestata.z));
	}
	vec4 seg = textureLod(tracce, p / tracce_lato, 0.0) * smoothstep(tracce_lato * 0.48, tracce_lato * 0.42, max(abs(p.x - w3d_player.x), abs(p.y - w3d_player.z)));
	gr *= 1.0 - 0.85 * seg.a;
	if (w3d_squarcio.z > 0.0) {      // dentro lo squarcio (autostrada, piscina...) c'e' un altro suolo
		vec2 qd = p - w3d_squarcio.xy;
		bool dentro = w3d_squarcio_via.z > 0.0 ? abs(dot(qd, w3d_squarcio_via.xy)) < w3d_squarcio.z && abs(dot(qd, vec2(-w3d_squarcio_via.y, w3d_squarcio_via.x))) < w3d_squarcio_via.z - 0.4 : length(qd) < w3d_squarcio.z - 0.4;
		gr = dentro ? 0.0 : gr;
	}
	float an = b * 6.2832;
	vec3 v = VERTEX * vec3(gr, gr * alta * (0.7 + 0.5 * c / max(quanta, 0.01)), gr);
	v.xz = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * v.xz;
	su = UV.y;
	float k = su * su;
	float raf = vento_raffica(p);      // la stessa raffica che piega gli alberi e il fumo
	v.xz += vento.xy * min(vento.z, 1.7) * (raf * 0.17 + 0.03 + sin(TIME * 2.4 + dot(p, vento.xy) * 1.4 + b * 2.0) * (0.022 + 0.035 * raf)) * k * step(0.01, gr);
	vec2 d = p - w3d_player.xz;
	float q = smoothstep(0.95, 0.15, length(d));          // si piega dove passa l'eroe
	v.xz += normalize(d + 0.001) * q * 0.32 * k * step(0.01, gr);
	v.y *= 1.0 - q * 0.5;
	v.xz += vec2(cos(an * 3.0), sin(an * 3.0)) * seg.b * 0.16 * k * step(0.01, gr);      // dove qualcuno e' passato resta coricata, e si rialza piano
	v.y *= 1.0 - 0.68 * seg.b;
	vec3 w = vec3(p.x, elev(p), p.y) + v;
	float dist = length(w.xz - w3d_player.xz);
	w.y -= curve * dist * dist;
	VERTEX = w;
	NORMAL = vec3(0.0, 1.0, 0.0);
	vec3 verde = mix(vec3(0.040, 0.050, 0.032), vec3(0.074, 0.067, 0.044), a * mt_h(cs + 71.0));
	verde = mix(verde, vec3(0.042, 0.054, 0.050), bio == 1 ? 0.6 : 0.0);
	verde = mix(verde, vec3(0.026, 0.056, 0.024), bio == 2 ? 0.5 : 0.0);
	verde = mix(verde, vec3(0.034, 0.052, 0.034), bio == 3 ? 0.5 : 0.0);
	verde = bio == 4 ? mix(verde, vec3(0.078, 0.070, 0.058), 0.7) : bio == 6 ? vec3(0.030, 0.026, 0.026) : verde;
	tin = mix(verde * (0.85 + 0.3 * b), vec3(0.36, 0.41, 0.5), neve * 0.7);
	tin = mix(tin, tin * vec3(0.55, 0.16, 0.14) + vec3(0.016, 0.001, 0.001), smoothstep(0.25, 0.7, seg.g) * 0.8);
	tin *= 1.0 - 0.75 * seg.a;
	tin *= 1.0 - 0.42 * w3d_sporco;      // in prima persona i ciuffi sono a un palmo dagli occhi: piu' cupi
}

void fragment() {
	ALBEDO = tin * mix(0.50 + 0.30 * materia_morbida, 1.25 - 0.15 * materia_morbida, floor(su * 4.0 + 0.5) / 4.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 1.0;
}

void light() {
	vec3 vicina = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += vicina / (1.0 + 0.5 * max(vicina.r, vicina.g));
}
