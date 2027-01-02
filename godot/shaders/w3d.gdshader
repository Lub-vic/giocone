shader_type spatial;
// Mondo 3D low-poly: colori nei vertici, normali piatte, curvatura "pianetino", dissolvenza a bolla e luci finte.
render_mode cull_disabled, world_vertex_coords, specular_disabled, diffuse_lambert;

#include "materia.gdshaderinc"

global uniform vec3 w3d_player;
global uniform sampler2D w3d_elev : filter_linear;
global uniform vec4 w3d_elev_info;   // xy = 1 / dimensioni della mappa (celle), z = scala delle quote (0 = spente: interni)
global uniform vec4 w3d_side_cut;    // vista di fianco: xy = punto della strada, zw = verso la camera (zero = spenta)
global uniform vec4 w3d_arena;       // lo scontro col Casellante: xy = centro, zw = via (lunga quanto la parte sostituita, 0..1)
global uniform vec4 w3d_derby;       // il derby del Casellante: xy = centro del piazzale, z = raggio in cui il paese non si disegna (0 = spento)
global uniform vec4 w3d_squarcio;       // squarcio temporale (sorprese.gd): xy = centro, z = quanto e' aperto (celle; 0 = spento)
global uniform vec4 w3d_squarcio_via;   // se z > 0 lo squarcio e' una striscia: xy = verso, z = mezza larghezza
uniform float squarcio_fuori = 0.0;     // 1 = cio' che arriva con lo squarcio (e le figure): non si taglia
uniform float side_cut_exempt = 0.0;
uniform float near_cut = 0.0;       // cutscene: cio' che sta fra la camera e l'azione si dissolve (distanza dalla camera; 0 = spento)
uniform float hero_see = 1.0;       // trasparenza attorno all'eroe quando tetti, chiome e muri gli stanno davanti (0 = spenta)
uniform float hero_su = 0.0;        // di quanto l eroe sta sopra il terreno (la scalinata del rito): il buco si misura da li, non da terra
uniform float near_cut_y = 2.5;     // solo sopra questa quota: terreno ed eroe restano
uniform float base_y = 0.0;         // quota del suolo per chi sta fuori dal mondo (la collina del rituale): da qui si misura quanto e' alto un oggetto disegnato
uniform float ground_follow = 1.0;  // 0 = oggetti in volo: non seguono il terreno vertice per vertice (si deformerebbero)

float elev(vec2 p) {
	if (w3d_elev_info.z <= 0.0) {
		return 0.0;
	}
	vec2 uv = clamp(p * w3d_elev_info.xy, vec2(0.0), vec2(1.0));
	return textureLod(w3d_elev, uv, 0.0).r * w3d_elev_info.z;
}
const float SIDE_SLOPE = 0.11;     // di fianco: oltre questa pendenza sopra il terreno non resta nulla (si storcerebbe)

float slope(vec2 p) {
	vec2 g = vec2(elev(p + vec2(1.5, 0.0)) - elev(p - vec2(1.5, 0.0)), elev(p + vec2(0.0, 1.5)) - elev(p - vec2(0.0, 1.5)));
	return length(g) / 3.0;
}

uniform float curve = 0.017;       // quanto il mondo si piega verso il basso allontanandosi
uniform float fade_a = 54.0;       // inizio della bolla: gli oggetti iniziano a sprofondare
uniform float fade_b = 72.0;       // fine della bolla: spariti
uniform float gamma_in = 1.0;      // 2.2: converte i colori sRGB dei personaggi in lineare (evita il lavaggio)
uniform float boost = 1.0;         // luminosita' del materiale (personaggi piu' brillanti)
uniform float malato = 0.0;        // grafica nuova, interni: quanto e' malata la luce di cio' che brilla (scripts/materia.gd)
uniform float trama_k = 1.0;       // grafica nuova: quanto si sente la trama (dentro casa meno: scripts/materia.gd)
uniform float sat_k = 1.0;         // saturazione del materiale
uniform float mat_base = 0.0;      // grafica nuova, torre della scalata: materiale di cio' che non ne ha uno (pietra), con la vena girata insieme al pezzo
uniform float patt = 1.0;          // trame calcolate: tegole sui tetti, blocchi sui muri (T per accenderle/spegnerle)
// le trame DIPINTE degli edifici (assets/trame/mondo.png, tools/trame_mondo.py): R pietra, G legno, B intonaco, A paglia.
// Il materiale e la venatura arrivano dal costruttore (CUSTOM0: venatura xyz, materiale w). Grigio 128 = colore intatto.
global uniform sampler2D w3d_trame : filter_linear_mipmap, repeat_enable;
uniform float trame = 1.0;         // forza delle trame dipinte (0 = spente)
uniform float hero_glow = 1.0;
uniform float lamp_cap = 0.0;      // tetto alla luce raccolta da falo', lanterne e alone insieme (0 = nessun tetto)
uniform float floor_min = 0.62;     // luminosita' minima (piu' bassa = piu' contrasto fra luce e buio)     // luminescenza continua attorno all'eroe, sempre presente
uniform vec4 arsi[10];             // cio' che brucia o e' bruciato (scripts/incendio.gd): x, z, raggio, quota a cui e' arrivato il nero
uniform int arsi_n = 0;
uniform sampler2D tracce : filter_linear, repeat_enable, hint_default_transparent;      // INTERNI: i segni per terra (scripts/tracce.gd): R orma, G sangue, A bruciato
uniform float tracce_on = 0.0;
uniform vec3 patina = vec3(0.0);   // cio' che il luogo posa sulle cose: x neve (ghiacci), y cenere (fonderie), z muschio (palude, bosco)
uniform vec4 girano[4];           // figure che si voltano verso l'eroe (scripts/vita.gd): x, z, raggio, angolo
uniform int girano_n = 0;
uniform vec4 buie[12];            // case con le finestre spente: x, z, raggio, quanto
uniform int buie_n = 0;
uniform vec4 lamps[16];
uniform vec3 lamp_col[16];         // colore di ogni luce; (0,0,0) = calda di default            // luci finte di torce, finestre e fuochi: xyz posizione, w intensita'

// OGGETTI DISEGNATI (5 dic): alberi, rocce, barili, lampioni, recinti... (W3DBuilder.segna_disegno: materiale + 16)
// si disegnano come i personaggi: due toni piatti col bordo che trema, un poco storti e che tremano a scatti.
// Gli edifici e il terreno restano come sono. disegno_oggetti (Impostazioni progetto > Shader Globals): 0 = spento
global uniform float disegno_oggetti;
global uniform float cel_shading;       // 1 = cell shading (menu debug): toni netti su oggetti e personaggi
global uniform float w3d_sporco;       // prima persona: sporco sulle pareti (0 = spento)
global uniform float disegno_contrasto;
global uniform float disegno_scena;   // 1 = cutscene in corso
const float DIS_FPS = 7.0;          // scatti al secondo, come i personaggi
const float DIS_BOIL = 0.035;        // quanto tremano i vertici
const float DIS_STORTO = 0.22;      // quanto pendono (per unita' di altezza)
const float DIS_TRAME = 0.5;        // le trame dipinte sugli oggetti disegnati: a meta' forza

varying vec3 wpos;
varying vec4 vcol;
varying vec4 mat_v;
varying float dis_v;
varying vec3 tremo;

// la scena dell arrivo al campanile alto: (x, z del centro, quota dove inizia, quota dove sparisce); w = 0 spento
uniform vec4 torre_nube = vec4(0.0);

vec3 dh3(vec3 p) { p = fract(p * vec3(.1031, .1030, .0973)); p += dot(p, p.yxz + 33.33); return fract((p.xxy + p.yxx) * p.zyx); }
float dh1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float nube_vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dh1(i), dh1(i + vec2(1.0, 0.0)), f.x), mix(dh1(i + vec2(0.0, 1.0)), dh1(i + vec2(1.0, 1.0)), f.x), f.y); }
float dvn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dh1(i), dh1(i + vec2(1, 0)), f.x), mix(dh1(i + vec2(0, 1)), dh1(i + vec2(1, 1)), f.x), f.y); }

void vertex() {
	float cw = CUSTOM0.w;
	bool volta = cw > 63.5;      // solo le figure che si voltano, non cio' che hanno attorno
	cw -= volta ? 64.0 : 0.0;
	for (int i = 0; i < (volta ? girano_n : 0); i++) {
		vec2 gd = VERTEX.xz - girano[i].xy;
		if (length(gd) < girano[i].z && VERTEX.y > (girano[i].z < 0.7 ? 0.85 : 0.18)) {      // l'impiccato gira dal palco in su, lo spaventapasseri tutto
			float ga = girano[i].w * (girano[i].z < 0.7 ? 1.0 - smoothstep(3.0, 3.95, VERTEX.y) : 1.0);
			VERTEX.xz = girano[i].xy + vec2(gd.x * cos(ga) + gd.y * sin(ga), gd.y * cos(ga) - gd.x * sin(ga));
		}
	}
	VERTEX.y += elev(VERTEX.xz) * ground_follow;      // quota del terreno: tutto il mondo (case, alberi, personaggi) sale e scende con le colline
	wpos = VERTEX;
	vcol = COLOR;
	tremo = vec3(0.0);
	float segnato = step(15.5, cw);
	mat_v = vec4(CUSTOM0.xyz, cw - 16.0 * segnato);
	dis_v = segnato * step(0.5, disegno_oggetti);
	if (mat_base > 0.5) {
		if (mat_v.w < 0.5 && COLOR.a > 0.99 && COLOR.g < COLOR.r * 1.12) {
			mat_v.w = mat_base;
		}
		mat_v.xyz = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz)) * mat_v.xyz;      // solo il giro: la lunghezza porta un dato (fronde)
	}
	if (dis_v > 0.5) {
		// storti: pendono un poco, ognuno dalla sua parte (la spinta cambia piano da un posto all'altro), e tremano a scatti
		float alto = max(VERTEX.y - base_y - elev(VERTEX.xz) * ground_follow, 0.0);
		vec2 pende = vec2(dvn(VERTEX.xz * 0.15) - 0.5, dvn(VERTEX.xz * 0.15 + 7.3) - 0.5);
		VERTEX.xz += pende * DIS_STORTO * alto;
		// il tremolio da disegno. Nella grafica nuova (rimesso il 29 dic) trema la sagoma e basta: la luce si calcola sul pezzo fermo, se no i pezzi piccoli sfarfallano; le chiome a meta'
		vec3 trema = (dh3(VERTEX * 3.0 + floor(TIME * DIS_FPS) * 3.1) - 0.5) * DIS_BOIL * mix(1.0, mat_v.w > 10.5 && mat_v.w < 14.45 ? 1.3 : 2.2, materia);      // piu' ampio di prima: a grana grossa mezzo pixel non si vedrebbe
		if (materia > 0.5) {      // i punti vicini si muovono insieme: trema la sagoma, scritte e ferri sottili restano leggibili
			vec3 pt = VERTEX * 1.9 + floor(TIME * DIS_FPS) * vec3(3.1, 7.7, 5.3);
			trema = sin(pt.yzx * 2.1 + sin(pt.zxy * 1.3) * 1.7) * 0.40 * DIS_BOIL * (mat_v.w > 10.5 && mat_v.w < 14.45 ? 1.3 : 2.4);
		}
		trema *= mix(1.0, smoothstep(0.15, 0.80, alto), materia);      // cio' che sta a terra e' fermo (lastre, mattonelle, tappeti, ciottoli): trema solo quel che si alza dal suolo
		// il tremolio e' misurato per la camera del gioco, alta fra 22 e 36 celle: da vicino (cutscene, prima persona) la stessa
		// misura diventava un salto di dieci pixel. Cala con la distanza, cosi' sullo schermo non cresce mai
		trema *= pow(clamp(distance((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, MAIN_CAM_INV_VIEW_MATRIX[3].xyz) / 22.0, 0.0, 1.0), 1.5);
		trema *= mix(1.0, 0.15, step(0.5, disegno_scena));      // nelle cutscene il tremolio resta appena percettibile (31 dic): intero e 0.3 erano troppo, fermo mancava
		VERTEX += trema;
		tremo = trema * materia;
		if (mat_v.w > 10.5 && mat_v.w < 14.45 && materia > 0.5) {      // il vento passa fra le chiome, piano
			// la fase cambia lentamente nello spazio: una chioma si piega tutta insieme (con una fase per vertice si gonfiava, come un respiro)
			vec2 verso = vento.xy;
			float lungo = dot(wpos.xz, verso);
			float raf = vento_raffica(wpos.xz);      // la raffica attraversa il bosco
			float fase = lungo * 0.10 + dvn(wpos.xz * 0.06) * 6.0;
			float leva = alto * min(alto, 5.0) * 0.012 * min(vento.z, 1.6);      // ferma alla base, sempre piu' libera in alto
			VERTEX.xz += verso * leva * (raf * 0.85 + sin(TIME * 1.5 - fase) * (0.10 + 0.22 * raf));
			VERTEX.xz += vec2(-verso.y, verso.x) * leva * sin(TIME * 1.1 - fase * 1.3) * 0.10;
		}
		if (mat_v.w > 7.3 && mat_v.w < 7.5 && materia > 0.5) {      // fiammelle (OggettiScene._fiammella): lo stoppino e' fermo, la punta va col vento e guizza
			float raf = vento_raffica(wpos.xz);
			float leva = length(mat_v.xyz);
			float guizzo = sin(TIME * 13.0 + wpos.x * 5.0) * sin(TIME * 7.3 + wpos.z * 7.0);
			VERTEX.xz += (vento.xy * min(vento.z, 1.8) * (0.12 + 0.62 * raf) + vec2(guizzo, -guizzo) * 0.13) * leva;
			VERTEX.y -= leva * 0.22 * raf * min(vento.z, 1.8);
		}
		if (mat_v.w > 7.1 && mat_v.w < 7.3) {      // stracci, panni, bandiere (OggettiScene._stoffa): poco, che non si stacchino da dove pendono
			float raf = vento_raffica(wpos.xz);
			float ff = dot(wpos.xz, vento.xy) * 1.7 - wpos.y * 1.1;
			VERTEX.xz += vento.xy * min(vento.z, 1.8) * min(max(alto - 0.4, 0.0) * 0.05, 0.075) * (raf * 0.8 + sin(TIME * 3.1 + ff) * (0.18 + 0.45 * raf));
		}
	}
	vec2 d = VERTEX.xz - w3d_player.xz;
	float dist = length(d);
	float f = smoothstep(fade_a, fade_b, dist);
	VERTEX.y -= curve * dist * dist + f * 18.0;
}

float lum_mix(float l) {
	return mix(1.0, l, 0.55);
}

float hsh(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

// un canale della trama dipinta, piu' una seconda mano larga e spostata (il disegno non si ripete uguale)
float paint(vec2 uv, int ch) {
	vec4 a = texture(w3d_trame, uv);
	vec4 b = texture(w3d_trame, uv * 0.43 + vec2(0.37, 0.61));
	float x = ch == 0 ? a.r : (ch == 1 ? a.g : (ch == 2 ? a.b : a.a));
	float y = ch == 0 ? b.r : (ch == 1 ? b.g : (ch == 2 ? b.b : b.a));
	return pow(max(x / 0.502, 0.05), 1.0) * pow(max(y / 0.502, 0.05), 0.45);
}

void fragment() {
	// il sostegno di un fuoco (cesto, palo, braciere) non fa ombra alla sua stessa fiamma: era un disco nero ai piedi della torcia
	if (IN_SHADOW_PASS && (dis_v > 0.5 || (mat_v.w > 6.5 && mat_v.w < 8.5))) {      // disegnati, ferro, cera e fiamme: mai i muri
		vec3 fonte = INV_VIEW_MATRIX[3].xyz;
		if (distance(wpos.xz, fonte.xz) < 0.9 && abs(fonte.y - wpos.y) < 7.0) {
			discard;
		}
	}
	if (torre_nube.w > torre_nube.z && wpos.y > torre_nube.z - 4.0 && distance(wpos.xz, torre_nube.xy) < 8.0) {
		float n = nube_vn(vec2(wpos.x + wpos.z, wpos.y * 1.6) * 0.45 + vec2(TIME * 0.12, 0.0));
		if (smoothstep(torre_nube.z, torre_nube.w, wpos.y + (n - 0.5) * 9.0) > fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))))) {
			discard;
		}
	}
	// nell autostrada del Casellante alberi ed erba del paese di prima spariscono (il terreno resta)
	if (side_cut_exempt < 0.5 && dot(w3d_arena.zw, w3d_arena.zw) > 0.0001) {
		float ak = length(w3d_arena.zw);
		vec2 au = w3d_arena.zw / ak;
		vec2 ad = wpos.xz - w3d_arena.xy;
		float lungo = dot(ad, au);
		float largo = dot(ad, vec2(-au.y, au.x));
		if (lungo > -32.0 * ak && lungo < 22.0 * ak && largo > -7.0 && largo < 26.0 && wpos.y > elev(wpos.xz) + 0.12) {
			discard;
		}
	}
	if (side_cut_exempt < 0.5 && w3d_derby.z > 0.0 && distance(wpos.xz, w3d_derby.xy) < w3d_derby.z && wpos.y > elev(wpos.xz) + 0.35) {
		discard;
	}
	if (w3d_squarcio.z > 0.0 && squarcio_fuori < 0.5 && wpos.y > elev(wpos.xz) + 0.10) {
		vec2 qd = wpos.xz - w3d_squarcio.xy;
		float mosso = sin(wpos.x * 1.9 + wpos.z * 0.7) * 0.35 + sin(wpos.z * 2.3 - wpos.x * 1.1) * 0.30;
		if (w3d_squarcio_via.z > 0.0) {
			if (abs(dot(qd, w3d_squarcio_via.xy)) < w3d_squarcio.z && abs(dot(qd, vec2(-w3d_squarcio_via.y, w3d_squarcio_via.x))) < w3d_squarcio_via.z + mosso) {
				discard;
			}
		} else if (length(qd) < w3d_squarcio.z + mosso) {
			discard;
		}
	}
	// cio' che si alza davanti alla strada non si disegna: il terreno e le cose basse restano
	if (side_cut_exempt < 0.5 && dot(w3d_side_cut.zw, w3d_side_cut.zw) > 0.5
			&& dot(wpos.xz - w3d_side_cut.xy, w3d_side_cut.zw) > 1.5 && wpos.y > elev(wpos.xz) + 0.45) {
		discard;
	}
	if (side_cut_exempt < 0.5 && dot(w3d_side_cut.zw, w3d_side_cut.zw) > 0.5
			&& wpos.y > elev(wpos.xz) + 0.4 && slope(wpos.xz) > SIDE_SLOPE) {
		discard;
	}
	if (near_cut > 0.0 && side_cut_exempt < 0.5 && wpos.y > near_cut_y) {
		float dz = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (length(VERTEX) < near_cut - dz * 4.0) {
			discard;
		}
	}
	// l'eroe sotto un albero, un tetto o dietro un muro: attorno a lui, cio' che gli sta davanti alla camera si dissolve
	// (nelle ombre no: li' la "camera" e' la fiamma, e attorno all'eroe le ombre si bucavano e cambiavano forma camminando)
	if (!IN_SHADOW_PASS && hero_see > 0.0 && side_cut_exempt < 0.5 && near_cut <= 0.0 && dot(w3d_side_cut.zw, w3d_side_cut.zw) < 0.5) {
		float hg = elev(w3d_player.xz) + hero_su;
		if (wpos.y > hg + 1.5) {
			vec3 hv = (VIEW_MATRIX * vec4(w3d_player.x, hg + 1.0, w3d_player.z, 1.0)).xyz;
			float fd = -VERTEX.z;
			float hd = -hv.z;
			if (hd > 0.5 && fd > 0.0 && fd < hd - 0.6) {
				// distanza dall'eroe sul piano dello schermo, in unita' di mondo alla sua profondita'
				float sd = length(VERTEX.xy / fd - hv.xy / hd) * hd;
				float dz2 = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
				if (sd < 3.4 - dz2 * 1.6) {
					discard;
				}
			}
		}
	}
	vec3 fermo = VERTEX - mat3(VIEW_MATRIX) * tremo;
	vec3 fn = mt_norma(cross(dFdx(fermo), dFdy(fermo)));
	if (dot(fn, VIEW) < 0.0) {
		fn = -fn;
	}
	NORMAL = fn;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(fn, 0.0)).xyz);
	vec3 col = vcol.rgb;
	float morb = 0.0;
	{
		float ll = dot(col, vec3(0.3, 0.59, 0.11));
		col = pow(col, vec3(gamma_in));
		ll = dot(col, vec3(0.3, 0.59, 0.11));
		col = mix(vec3(ll), col, sat_k) * boost;
	}
	int mat_id = int(mat_v.w + 0.5);
	if (mat_id >= 11 && materia < 0.5) {
		mat_id = 0;      // il fogliame esiste solo nella grafica nuova
	}
	if ((patt > 0.5 || dis_v > 0.5) && vcol.a > 0.99 && mat_id < 7) {
		// la trama e' ancorata al mondo: normale e direzione delle file dalla geometria NON piegata (niente scorrimento)
		vec3 wnw = mt_norma(cross(dFdx(wpos), dFdy(wpos)));
		float ny = abs(wnw.y);
		vec3 tg = cross(wnw, vec3(0.0, 1.0, 0.0));
		tg = length(tg) > 0.05 ? normalize(tg) : vec3(1.0, 0.0, 0.0);
		float s = dot(wpos, tg);
		bool roof = ny > 0.22 && ny < 0.9;
		bool wall = ny <= 0.22;
		if (mat_id > 0 && trame > 0.0) {
			// la superficie dipinta secondo il materiale: sulle pareti in verticale (le colature scendono), sopra in pianta
			vec2 uv = ny > 0.75 ? wpos.xz : vec2(s, -wpos.y);
			float k = 1.0;
			float forza = 1.05;
			if (mat_id == 3) {
				// legno: le venature corrono lungo il pezzo (trave, asse, tronco), le assi si affiancano di traverso
				vec3 g = mat_v.xyz;
				if (dot(g, g) < 0.01 || abs(dot(normalize(g), wnw)) > 0.9) {
					g = ny > 0.75 ? vec3(1.0, 0.0, 0.0) : tg;      // testa del pezzo o venatura sconosciuta
				}
				g = normalize(g - wnw * dot(g, wnw));
				vec3 bt = cross(wnw, g);
				k = paint(vec2(dot(wpos, g) / 2.6, dot(wpos, bt) / 1.2), 1);
				forza = 1.15;
			} else if (mat_id == 5) {
				// paglia: i fili scendono lungo la falda
				vec3 down = normalize(cross(tg, wnw));
				k = paint(vec2(s / 1.6, dot(wpos, down) / 1.6), 3);
				forza = 1.1;
			} else if (mat_id == 2) {
				k = paint(uv / 2.8, 2);
			} else if (mat_id == 6) {
				k = paint(uv / 3.2, 0);
			} else if (mat_id == 4) {
				k = paint(uv / 2.2, 0);
				forza = 0.85;
			} else {
				k = paint(uv / 2.5, 0);
			}
			col *= pow(k, forza * trame * (dis_v > 0.5 ? DIS_TRAME : 1.0));
		}
		// blocchi di muratura e file di tegole: sulle facce senza materiale come prima, poi solo pietra (muri) e tegole (tetti)
		if (mat_id == 1) {
			roof = false;
		} else if (mat_id == 4) {
			wall = false;
		} else if (mat_id != 0) {
			roof = false;
			wall = false;
		}
		if ((roof || wall) && dis_v < 0.5 && materia < 0.5) {
			float ch = roof ? 0.72 : 0.9;
			float cs = roof ? 1.6 : 2.1;
			float yy = wpos.y / ch;
			float row = floor(yy);
			float fy = fract(yy);
			float su = s / cs + mod(row, 2.0) * 0.5;
			float fx = fract(su);
			float v = hsh(floor(su) + row * 17.0);
			col *= 0.93 + 0.14 * v;
			// giunti morbidi, senza spigoli: solo un velo piu' scuro, in armonia con le facce piatte
			float line = min(min(fy, 1.0 - fy) * 1.6, min(fx, 1.0 - fx) * 0.9);
			float giunto = (1.0 - smoothstep(0.0, 0.16, line)) * (roof ? 0.28 : 0.22);
			if (w3d_sporco > 0.0) {
				// niente file regolari: i giunti spariscono a tratti, le assise sono sfalsate e ogni blocco ha il suo tono
				giunto *= 0.4 * smoothstep(0.45, 0.8, dvn(vec2(s * 1.7, wpos.y * 2.3) + row * 5.0));
				col *= 1.0 + (hsh(floor(su) * 3.7 + row * 11.0) - 0.5) * 0.35 * w3d_sporco;
			}
			col *= 1.0 - giunto;
		}
	}
	if (w3d_sporco > 0.0 && dis_v < 0.5 && vcol.a > 0.99 && gamma_in < 1.5) {
		// prima persona: sporco uniforme sulle pareti (fuliggine, ruggine, colate verticali), ancorato al mondo
		vec3 wg = mt_norma(cross(dFdx(wpos), dFdy(wpos)));
		float vert = 1.0 - smoothstep(0.25, 0.85, abs(wg.y));
		vec2 pp = vec2(wpos.x + wpos.z, wpos.y);
		float n1 = dvn(pp * vec2(2.6, 0.55));
		float n2 = dvn(pp * vec2(7.0, 1.3) + 3.7);
		float n3 = dvn(pp * 1.1 + 9.1);
		float colata = smoothstep(0.42, 0.85, n1 * 0.6 + n2 * 0.4);
		float chiazza = smoothstep(0.35, 0.8, n3);
		float basso = 1.0 - smoothstep(0.0, 1.6, wpos.y - base_y);
		vec3 fumo = vec3(0.34, 0.31, 0.29);
		vec3 rug = vec3(1.0, 0.62, 0.4);
		float forza = w3d_sporco * (0.35 + 0.65 * vert);
		col *= mix(vec3(1.0), fumo, clamp(colata * 0.8 + chiazza * 0.35 + basso * 0.3, 0.0, 1.0) * forza);
		col *= mix(vec3(1.0), rug, chiazza * (1.0 - colata) * 0.35 * forza);
		col *= 1.0 - 0.18 * forza * dvn(pp * 24.0);
		// imperfezioni: variazioni larghe di tono, crepe sottili, scheggiature e puntini di ruggine
		float larga = dvn(wpos.xz * 0.9 + wpos.y * 0.7) * 0.6 + dvn(wpos.xy * 2.1 + 5.0) * 0.4;
		col *= 1.0 + (larga - 0.5) * 0.7 * forza;
		float crepa = 1.0 - abs(dvn(pp * vec2(3.2, 2.4) + 1.3) * 2.0 - 1.0);
		col *= 1.0 - smoothstep(0.95, 0.99, crepa) * 0.4 * forza * smoothstep(0.7, 0.95, vert);
		float sch = smoothstep(0.8, 0.9, dvn(pp * 9.0 + 17.0));
		col *= 1.0 - sch * 0.35 * forza;
		float punti = smoothstep(0.84, 0.9, dvn(pp * 16.0 + 31.0));
		col = mix(col, col * vec3(1.5, 0.8, 0.45), punti * 0.5 * forza);
	}
	float mt_r = 1.0;
	if (mat_id >= 11 && vcol.a > 0.99) {
		// LE CHIOME: le fronde sono pezzi veri (AlberiNuovi). Qui la luce, che segue la massa intera invece delle singole
		// facce, e una trama leggera che segue il pezzo: foglioline sulle fronde, aghi sui rami dei pini, corteccia per il lungo
		vec3 tondo = mt_norma(mat_v.xyz);
		float su = clamp((mat_v.w - float(mat_id)) / 0.8 + 0.5, 0.0, 1.0);      // dal basso all'alto della massa
		vec3 nw = mt_norma(tondo + wn * 0.55);
		if (mat_id == 17) {      // terreno in pendenza (la collina del rito): terra e muschio, roccia dove e' ripido; la luce e' liscia
			vec2 qt = (floor(wpos.xz * MT_TEXEL) + 0.5) / MT_TEXEL;
			float n1 = mt_vn(qt * 0.42 + 9.0) * 0.65 + mt_vn(qt * 1.5) * 0.35;
			float n2 = mt_vn(qt * 5.5);
			vec3 suolo = mix(vec3(0.098, 0.084, 0.074), vec3(0.060, 0.076, 0.050), smoothstep(0.36, 0.60, n1)) * (0.78 + 0.44 * n2);
			float ban = mt_vn(vec2(dot(qt, vec2(0.3, 0.22)), wpos.y * 3.2 + n1 * 2.0));
			vec3 sasso = vec3(0.135, 0.130, 0.140) * (0.66 + 0.55 * ban) * (0.88 + 0.24 * n2);
			col = mix(sasso * 0.72, suolo * 0.50, smoothstep(0.66, 0.84, tondo.y + (n1 - 0.5) * 0.22));
			nw = mt_norma(tondo + vec3(mt_vn(qt * 2.1) - 0.5, 0.0, mt_vn(qt * 2.1 + 31.0) - 0.5) * 0.55);
		} else if (mat_id == 18) {      // acqua ferma (stagni, pozze): la stessa dei fiumi (w3d_ground.gdshader), con la riva che esce dal rumore
			vec2 w = wpos.xz;
			float e = length(mat_v.xz) + (mt_vn(w * 1.3 + 61.0) - 0.5) * 0.26 + (mt_vn(w * 4.5 + 13.0) - 0.5) * 0.15 + (mt_vn(w * 12.0) - 0.5) * 0.07;
			if (e > 0.86) {
				discard;
			}
			vec2 dev = vec2(mt_vn(w * 0.37 + 5.0), mt_vn(w * 0.37 + 41.0)) * 2.0;
			float onda = mt_vn((w + dev) * vec2(1.3, 2.6) + TIME * vec2(0.07, 0.10)) * 0.6 + mt_vn((w - dev) * vec2(2.4, 4.0) - TIME * vec2(0.09, 0.06)) * 0.4;
			float fondo = 1.0 - smoothstep(0.34, 0.74, e);
			vec3 h2o = mix(vec3(0.044, 0.056, 0.044), vec3(0.014, 0.034, 0.036), fondo) + vec3(0.040, 0.056, 0.058) * smoothstep(0.035, 0.010, abs(onda - 0.55)) * smoothstep(0.44, 0.60, mt_vn(w * 1.9 - TIME * 0.05));      // creste sottili, non chiazze
			float len = smoothstep(0.55, 0.62, mt_vn(w * 0.9 + 21.0) * 0.6 + mt_vn(w * 2.9) * 0.4 - fondo * 0.08);
			h2o = mix(h2o, vec3(0.040, 0.064, 0.030) * (0.7 + 0.6 * mt_vn(w * 9.0)), len * 0.70);      // lenticchia d'acqua
			vec3 fango = vec3(0.046, 0.047, 0.038) * (0.75 + 0.5 * mt_vn(w * 5.0));
			col = mix(h2o, fango, smoothstep(0.75, 0.79, e)) * 0.55;
			nw = mt_norma(vec3((onda - 0.5) * 0.10, 1.0, (onda - 0.5) * 0.08));
		} else if (mat_id == 14) {
			vec3 lat = mt_norma(cross(wn, vec3(0.0, 1.0, 0.001)));
			float fibra = mt_vn(vec2(dot(wpos, lat) * 9.0 + mt_vn(wpos.xz * 2.0 + wpos.y * 1.3) * 2.2, wpos.y * 1.5));
			col *= 0.74 + 0.52 * fibra;
			col *= 1.0 - 0.35 * smoothstep(0.34, 0.22, fibra);      // le spaccature
			nw = wn;
		} else if (mat_id == 19) {      // pietra tagliata al chiuso (sotterranei_nuovi.gd): grana fine, umido che scurisce il piede dei muri, niente neve ne' muschio
			vec2 qs = vec2(dot(wpos.xz, vec2(0.8, 0.6)), wpos.y);
			col *= (0.93 + 0.14 * mt_vn(wpos.xz * 9.0 + wpos.y * 7.0)) * (0.94 + 0.12 * mt_vn(qs * vec2(2.0, 5.0)));
			float um = mt_vn(wpos.xz * 0.55 + 7.0) * 0.6 + mt_vn(wpos.xz * 2.1 + wpos.y * 0.8) * 0.4;
			col *= 1.0 - 0.34 * smoothstep(0.42, 0.78, um);
			col *= mix(0.62, 1.0, smoothstep(0.0, 0.9, wpos.y + 1.2 * smoothstep(0.55, 0.85, wn.y)));
			nw = wn;
		} else if (mat_id == 15) {      // massi e lastre: la forma la fanno i pezzi; qui grana, vene orizzontali appena accennate e cio' che si posa sopra
			float vena_r = mt_vn(vec2(dot(wpos.xz, vec2(0.35, 0.25)), wpos.y * 5.0 + mt_vn(wpos.xz * 1.1) * 1.2));
			float grana_r = mt_vn(wpos.xz * 9.0 + wpos.y * 7.0);
			col *= (0.90 + 0.20 * vena_r) * (0.90 + 0.20 * grana_r);
			float lr = dot(col, vec3(0.3, 0.59, 0.11));
			float posa = smoothstep(0.55, 0.85, wn.y);
			float chiazza = mt_vn(wpos.xz * 1.6 + 5.0) * 0.65 + mt_vn(wpos.xz * 5.3) * 0.35;
			if (lr > 0.30) {      // in vetta: neve
				col = mix(col, vec3(0.74, 0.80, 0.87), posa * smoothstep(0.30, 0.42, chiazza));
			} else if (lr > 0.075) {      // muschio spento, solo dove l'acqua si ferma
				col = mix(col, lr * vec3(0.78, 0.92, 0.56), posa * smoothstep(0.50, 0.62, chiazza) * 0.75);
			}
			nw = wn;
		} else {
			if (mat_id == 12) {      // cappelli dei funghi, fronde cadenti: chiazze fini, appena
				col *= 0.80 + 0.40 * (mt_vn(wpos.xz * 5.5 + wpos.y * 3.0) * 0.6 + mt_vn(wpos.xz * 13.0) * 0.4);
			}
			float lung = length(mat_v.xyz);
			bool pezzo = lung > 1.0002 && mat_id != 12;
			float u = abs((lung - 1.0) / 0.4 - 1.001);      // 0 al centro della fronda, 1 sull'orlo
			if (mat_id == 13) {
				if (pezzo) {      // il ramo del pino e' un pettine di aghi: tratti dalla costa in fuori, orlo a frangia (su = lungo il ramo)
					float ago = abs(fract(su * 15.0 - u * 1.3) - 0.5) * 2.0;
					if (u > 0.72 + 0.32 * ago) {
						discard;
					}
					col *= (0.90 + 0.14 * ago) * (0.84 + 0.22 * su);      // appena accennati: il ramo si legge dalla forma, piu' chiaro in punta
				}
				nw = mt_norma(tondo + wn * 0.35);
			} else if (mat_id == 11) {
				// trama leggera: foglie minute quasi dello stesso tono, buchi solo sull'orlo. Il volume lo fa la luce morbida
				// sulla massa intera; mai un tono per fronda (foglia gigante) ne' foglie nette su fondo scuro (mimetico)
				vec3 lf;
				float ds = 0.4; lf = vec3(0.5); if (!IN_SHADOW_PASS && VERTEX.z > -34.0) { ds = mt_foglia(wpos * 7.0, lf); }
				if (pezzo && u > 1.10 - ds * 0.85) {
					discard;
				}
				float t = 0.5 + 0.5 * dot(tondo, vec3(-0.33, 0.90, 0.28));
				col *= mix(0.42 + 0.40 * materia_morbida, 1.30 - 0.22 * materia_morbida, smoothstep(0.10, 1.0, t * 0.7 + su * 0.3));
				col *= (0.92 + 0.16 * lf.z) * mix(1.02, 0.90, smoothstep(0.30, 0.60, ds));
				col *= 0.86 + 0.28 * mt_vn(wpos.xz * 1.5 + wpos.y * 1.1);
				nw = mt_norma(tondo + wn * 0.22 + (lf - 0.5) * 0.22);
			}
		}
		wn = nw;
		NORMAL = mt_norma(mat3(VIEW_MATRIX) * nw);
	} else if (materia > 0.5 && vcol.a > 0.99 && gamma_in < 1.5) {
		// i gialli accesi di assi e paglia (capanne, palafitte) diventano legno e paglia vecchi; i rossi dei coppi restano
		float mas = max(col.r, max(col.g, col.b));
		float acceso = (mas - min(col.r, min(col.g, col.b))) / max(mas, 0.001);
		float gr = col.g / max(col.r, 0.001);
		float giallo = smoothstep(0.62, 0.78, gr) * (1.0 - smoothstep(1.0, 1.25, gr));
		if (mat_id == 5) {      // paglia: anche quella ocra
			giallo = 0.74 * smoothstep(0.25, 0.42, gr);
		} else if (mat_id == 3) {      // assi: un po' meno, l'arancio si spegne ma il legno resta caldo
			giallo = max(giallo, 0.75 * smoothstep(0.20, 0.32, gr));
		}
		giallo *= step(col.b, col.g);
		col = mix(col, vec3(dot(col, vec3(0.3, 0.59, 0.11))) * vec3(1.16, 0.98, 0.72), giallo * smoothstep(0.45, 0.8, acceso) * 0.82);
		// la materia: grana e rilievo a pixel, ancorati alla superficie NON piegata
		// (la direzione si prende dai numeri piccoli della camera e si arrotonda: moltiplicata per le centinaia di celle della
		// mappa, la minima imprecisione da un pixel all'altro diventava rumore)
		vec3 vicino = mat3(INV_VIEW_MATRIX) * fermo;
		vicino.y = wpos.y;
		vec3 wm = mt_norma(cross(dFdx(vicino), dFdy(vicino)));
		wm *= dot(wm, wn) < 0.0 ? -1.0 : 1.0;
		vec3 lat = vec3(1.0, 0.0, 0.0);
		vec3 giu = vec3(0.0, 0.0, 1.0);
		vec2 q = wpos.xz;
		if (wm.y < 0.95) {
			float az = dot(wm.xz, wm.xz) > 1e-6 ? round(atan(wm.z, wm.x) * 12.0) / 12.0 : 0.0;      // il sotto dei pezzi, voltato in giu', non ha un verso: l'angolo non sarebbe un numero
			float ripa = max(round(length(wm.xz) * 24.0) / 24.0, 0.25);       // seno della pendenza
			lat = vec3(-sin(az), 0.0, cos(az));
			giu = mt_norma(vec3(cos(az) * wm.y, -ripa, sin(az) * wm.y));
			q = vec2(dot(wpos.xz, lat.xz), -wpos.y / ripa);
		}
		int mm = mat_id == 7 ? 0 : mat_id;
		if (mm == 3 && dis_v < 0.5 && wm.y > 0.3 && wm.y < 0.92) {
			mm = 4;      // i tetti di assi diventano scandole, a file che scendono
		} else if (mm == 3 && dot(mat_v.xyz, mat_v.xyz) > 0.01 && abs(dot(mt_norma(mat_v.xyz), wm)) < 0.9) {
			vec3 vena = mt_norma(round(mt_norma(mat_v.xyz) * 24.0));
			vec3 wq = mt_norma(round(wm * 12.0));
			vec3 trav = cross(wq, vena);
			q = vec2(dot(wpos, vena), dot(wpos, trav));
			lat = vena;
			giu = mt_norma(trav);
		}
		if (mat_id >= 8) {
			// pezzi modellati uno per uno (tetti veri): la grana della piazzetta, senza file disegnate ne' chiazze
			if (mat_id == 10) {      // travi e assi delle case: la vena corre nel verso del pezzo
				vec3 vena = mt_norma(round(mt_norma(mat_v.xyz) * 24.0));
				vec3 wq = mt_norma(round(wm * 12.0));
				lat = mt_norma(cross(wq, vena) + vec3(0.0001));
				giu = vena;
				q = vec2(dot(wpos, lat), dot(wpos, giu)) * 1.3;
			}
			vec2 cc = floor(q * 16.0);
			vec3 hh = mat_id >= 9 ? vec3(mt_legno(cc), mt_legno(cc + vec2(1.0, 0.0)), mt_legno(cc + vec2(0.0, 1.0)))
				: vec3(mt_coccio(cc), mt_coccio(cc + vec2(1.0, 0.0)), mt_coccio(cc + vec2(0.0, 1.0)));
			if (mat_id == 10) {
				hh = mix(vec3(0.5), hh, 0.45);      // sotto i piedi la vena si sente appena: sopra ci si combatte
			}
			hh = mix(vec3(0.5), hh, trama_k * (1.0 - 0.85 * materia_morbida));
			col = mix(col, vec3(dot(col, vec3(0.3, 0.59, 0.11))), mat_id == 10 ? 0.0 : 0.12) * (0.62 + hh.x * 0.76);
			NORMAL = mt_norma(fn - mat3(VIEW_MATRIX) * (lat * (hh.y - hh.x) + giu * (hh.z - hh.x)) * 0.9);
		} else {
		q = (floor(q * MT_TEXEL) + 0.5) / MT_TEXEL;
		vec2 g0 = mt_grana(mm, q);
		vec2 dg = vec2(mt_grana(mm, q + vec2(1.0 / MT_TEXEL, 0.0)).x, mt_grana(mm, q + vec2(0.0, 1.0 / MT_TEXEL)).x) - g0.x;
		dg *= MT_TEXEL / 12.0;      // stessa pendenza qualunque sia la finezza della trama
		dg = clamp(dg * 1.1, vec2(-0.55), vec2(0.55)) * trama_k * (1.0 - 0.9 * materia_morbida);
		col *= mix(1.0, g0.y / mt_media(mm), 0.8 * trama_k * (1.0 - 0.75 * materia_morbida));      // la chiarezza media resta quella di sempre: cambia solo la trama
		// il tempo: fuliggine e muffa a chiazze, colate scure. Niente riflessi: e' tutto opaco
		float sporco = mt_vn(q * 0.55 + 11.0) * 0.6 + mt_vn(q * 1.9 + 4.0) * 0.4;
		col = mix(col, vec3(dot(col, vec3(0.3, 0.59, 0.11))), 0.06);
		col *= mix(1.0, mm == 4 ? 1.06 - 0.36 * smoothstep(0.45, 0.8, sporco) : 1.10 - 0.52 * smoothstep(0.45, 0.8, sporco), trama_k * (1.0 - 0.6 * materia_morbida));
		if (mm == 4) {
			col = mix(col, col * vec3(0.55, 0.68, 0.42), smoothstep(0.55, 0.75, mt_vn(q * 0.9 + 40.0)) * 0.55);      // muschio
		}
		float bagna = materia_bagnato * smoothstep(0.3, 0.8, wm.y);
		col *= 1.0 - 0.35 * bagna;
		NORMAL = mt_norma(fn - mat3(VIEW_MATRIX) * (lat * dg.x + giu * dg.y));
		}
	}
	if (materia > 0.5 && malato > 0.01 && vcol.a > 0.99 && mat_id > 0) {
		// INTERNI, LO SPORCO (28 dic, «un po'», non molto): unto e fuliggine a chiazze per terra, colature che scendono dai muri
		vec3 ps = (floor(wpos * 16.0) + 0.5) / 16.0;
		float piano = smoothstep(0.55, 0.85, wn.y);
		float ch = mt_vn(ps.xz * 0.62 + ps.y * 0.5 + 23.0) * 0.55 + mt_vn(ps.xz * 2.7 + ps.y * 1.3 + 3.0) * 0.30 + mt_vn(ps.xz * 7.0 + ps.y * 5.0) * 0.15;
		float unto = smoothstep(0.50, 0.68, ch) * 0.40;
		float lungo = dot(ps.xz, vec2(-wn.z, wn.x));
		float cola = smoothstep(0.56, 0.78, mt_vn(vec2(lungo * 5.5, ps.y * 0.55 + 9.0))) * smoothstep(0.30, 0.60, mt_vn(vec2(lungo * 1.1 + 4.0, ps.y * 0.3)));
		float sp = max(unto, cola * 0.46 * (1.0 - piano));
		col = mix(col, dot(col, vec3(0.3, 0.59, 0.11)) * vec3(0.50, 0.42, 0.29), sp);
	}
	if (materia > 0.5 && materia_morbida > 0.0 && vcol.a > 0.99 && gamma_in < 1.5) {
		// morbida: tinte pastose, larghe e sfumate, che attraversano le fughe; in basso piu' cupe, in alto piu' chiare
		float larga = mt_vn(vec2(wpos.x + wpos.z * 0.7, wpos.y * 1.3 - wpos.z * 0.6) * 0.75 + 5.0) * 0.65 + mt_vn(vec2(wpos.x - wpos.z, wpos.y * 1.7 + wpos.z * 0.5) * 1.9) * 0.35;
		col *= mix(vec3(1.0), mix(vec3(0.72, 0.72, 0.84), vec3(1.34, 1.24, 1.08), larga), materia_morbida);
		morb = materia_morbida;
	}
	if (any(isnan(NORMAL))) {      // rete di sicurezza: un pixel non valido il bagliore lo spalmerebbe in una palla bianca
		NORMAL = fn;
	}
	if (dis_v > 0.5 && vcol.a > 0.99 && materia < 0.5) {
		// disegnati: luce e ombra in due toni, col confine che si muove a scatti (sopra le trame, leggere)
		float kk = max(VIEWPORT_SIZE.y / 440.0, 0.5);
		float fr = floor(TIME * DIS_FPS);
		float l = dot(wn, normalize(vec3(-0.5, 0.75, 0.45)));
		float lit = step(0.2 + (dvn(FRAGCOORD.xy * 0.03 / kk + fr) - 0.5) * 0.3, l);
		vec3 piena = col;
		vec3 ombra = col * vec3(0.48, 0.47, 0.6);
		col = mix(mix(col, ombra, disegno_contrasto), col, lit);
		if (cel_shading > 0.5) {
			// cell shading: tre toni netti (ombra, mezzo, luce), confini fermi, colori pieni
			float t = (step(0.12, l) + step(0.55, l)) * 0.5;
			vec3 chiaro = piena;
			vec3 scuro = chiaro * vec3(0.42, 0.42, 0.58);
			col = mix(scuro, chiaro, t);
			col = mix(vec3(dot(col, vec3(0.3, 0.59, 0.11))), col, 1.25);
		}
	}
	if (cel_shading > 0.5 && dis_v < 0.5 && vcol.a > 0.99) {
		// cell shading anche su edifici e il resto: tre toni netti dalla luce di scena, prima di luci finte ed effetti
		float l2 = dot(wn, normalize(vec3(-0.5, 0.75, 0.45)));
		float t2 = (step(0.12, l2) + step(0.55, l2)) * 0.5;
		col = mix(col * vec3(0.42, 0.42, 0.58), col, t2);
		col = mix(vec3(dot(col, vec3(0.3, 0.59, 0.11))), col, 1.25);
	}
	if (patina.x + patina.y + patina.z > 0.01 && materia > 0.5 && vcol.a > 0.99 && gamma_in < 1.5 && mat_id > 0 && (mat_id < 11 || mat_id == 15)) {
		// si posa dove puo' posarsi: sopra, a chiazze che si spezzano sugli spigoli; piu' fitta dove il vento la ammucchia
		float mu = dvn(wpos.xz * 0.55 + wpos.y * 0.21) * 0.6 + dvn(wpos.xz * 2.7 - wpos.y * 1.3) * 0.4;
		float fine_p = dvn(wpos.xz * 11.0 + wpos.y * 7.0);
		float po = wn.y + (mu - 0.5) * 0.95 + (fine_p - 0.5) * 0.22;
		float nv = smoothstep(0.42, 0.54, po) * patina.x;
		col = mix(col, vec3(0.092, 0.106, 0.138) * (0.80 + 0.30 * mu + 0.12 * fine_p), nv * 0.94);
		col *= 1.0 - 0.28 * patina.x * smoothstep(0.30, 0.42, po) * (1.0 - smoothstep(0.42, 0.50, po));      // l'ombra sotto l'orlo della neve
		float cn = smoothstep(0.34, 0.66, po) * patina.y;
		col = mix(col, vec3(0.040, 0.037, 0.036) * (0.75 + 0.5 * fine_p), cn * 0.86);
		float ful = patina.y * (1.0 - smoothstep(0.1, 0.5, abs(wn.y))) * smoothstep(0.30, 0.75, dvn(vec2((wpos.x + wpos.z) * 1.6, wpos.y * 0.35)));      // la fuliggine cola sui muri
		col *= 1.0 - 0.55 * ful - 0.18 * patina.y;
		float ms = smoothstep(0.62, 0.84, po) * patina.z;
		col = mix(col, vec3(0.026, 0.036, 0.016) * (0.65 + 0.7 * fine_p), ms * 0.80);
	}
	if (patina.y > 0.01 && materia > 0.5) {      // alle fonderie niente resta verde: edera, erbacce, gerani
		float verde = smoothstep(0.0, 0.35, (col.g - max(col.r, col.b)) / max(col.g, 0.001));
		col = mix(col, dot(col, vec3(0.3, 0.59, 0.11)) * vec3(0.95, 0.78, 0.62) * 0.7, verde * patina.y * 0.85);
	}
	if (patina.x + patina.y > 0.01 && materia > 0.5 && mat_id >= 11 && mat_id <= 13) {      // le foglie: bruciate alle fonderie, gelate in vetta
		float lf = dot(col, vec3(0.3, 0.59, 0.11));
		col = mix(col, lf * vec3(0.92, 0.72, 0.60) * 0.62, patina.y * 0.88);
		float br = patina.x * smoothstep(0.30, 0.75, wn.y + (dvn(wpos.xz * 3.1 + wpos.y) - 0.5) * 0.8);
		col = mix(mix(col, lf * vec3(0.80, 0.98, 0.95), patina.x * 0.60), vec3(0.092, 0.106, 0.138), br * 0.55);
	}
	if (tracce_on > 0.5 && vcol.a > 0.99 && gamma_in < 1.5 && wpos.y < 0.42 && wn.y > 0.35) {
		// SOTTERRANEI, I SEGNI PER TERRA: assorbiti dalla pietra, con la sua grana; nelle fughe il sangue si raccoglie e resta piu' scuro
		vec2 pt = (floor(wpos.xz * 16.0) + 0.5) / 16.0;
		float gr = mt_vn(pt * 9.0) * 0.6 + mt_vn(pt * 23.0) * 0.4;
		vec2 tw = pt + (vec2(mt_vn(pt * 6.0), mt_vn(pt * 6.0 + 19.0)) - 0.5) * 0.14;
		vec4 tr = texture(tracce, tw / 40.0) * smoothstep(19.2, 16.8, max(abs(wpos.x - w3d_player.x), abs(wpos.z - w3d_player.z))) * smoothstep(0.42, 0.22, wpos.y);
		if (tr.r + tr.g + tr.a > 0.01) {
			float fuga = smoothstep(0.012, 0.0, wpos.y);
			col *= 1.0 - 0.20 * smoothstep(0.30, 0.80, tr.r + (gr - 0.5) * 0.5) * (1.0 - fuga);      // la polvere calpestata: appena
			float sg = smoothstep(0.32, 0.70, tr.g + (gr - 0.5) * 0.42 + (mt_vn(pt * 3.1) - 0.5) * 0.25);
			col = mix(col, col * vec3(0.46, 0.13, 0.12) + vec3(0.022, 0.002, 0.002) * (1.0 - 0.6 * fuga), sg * 0.88);
			float br = smoothstep(0.12, 0.85, tr.a + (gr - 0.5) * 0.30 + (mt_vn(pt * 1.9) - 0.5) * 0.45);
			col = mix(col, vec3(0.018, 0.016, 0.016) + col * 0.16, br * 0.86);
		}
	}
	for (int i = 0; i < arsi_n; i++) {      // si annerisce dal basso, col bordo che cova
		vec4 A = arsi[i];
		float dd = length(wpos.xz - A.xy);
		float ra = abs(A.z);
		if (dd < ra) {
			float h = wpos.y - elev(wpos.xz) * ground_follow;
			float sasso = (mat_v.w > 0.5 && mat_v.w < 2.5) || (mat_v.w > 5.5 && mat_v.w < 6.5) ? 1.0 : 0.0;      // la pietra non brucia: si sporca
			float su = A.w - h - 0.7 + (dvn(vec2(wpos.x + wpos.z, h * 1.6) * 2.3) - 0.5) * 1.6;
			float nero = smoothstep(0.0, 0.9, su) * smoothstep(ra, ra * 0.86, dd);
			col = mix(col, vec3(0.020, 0.018, 0.018) + col * 0.10, nero * mix(0.92, 0.50, sasso));
			col += vec3(0.75, 0.13, 0.02) * smoothstep(0.0, 0.25, su) * smoothstep(0.75, 0.3, su) * step(0.0, A.z) * 0.16 * (1.0 - sasso);
		}
	}
	float em = (1.0 - vcol.a) * 2.6;
	if (vcol.a < 0.99) {
		for (int i = 0; i < buie_n; i++) {
			if (length(wpos.xz - buie[i].xy) < buie[i].z) {
				em *= 1.0 - buie[i].w;
				col *= 1.0 - 0.94 * buie[i].w;
			}
		}
	}
	vec3 add = vec3(0.26, 0.25, 0.31) * morb * (0.55 + 0.45 * wn.y);      // un velo di luce diffusa riempie fughe e lati bui
	for (int i = 0; i < 16; i++) {
		vec4 L = lamps[i];
		if (L.w > 0.0) {
			vec3 dd = L.xyz - wpos;
			float len = max(length(dd), 0.01);
			float a = L.w * smoothstep(12.0, 1.5, len);
			a *= a;
			float nl = max(dot(wn, dd / len), 0.0) * 0.6 + 0.4;
			vec3 lc = dot(lamp_col[i], vec3(1.0)) > 0.01 ? lamp_col[i] : vec3(0.90, 0.76, 0.64);
			add += lc * a * nl;
		}
	}
	float dist = length(wpos.xz - w3d_player.xz);
	// alone dell'eroe: cuore caldo e pallido che sfuma dolcemente, per pixel (nessun blocco, nessun quadrato)
	float hg = 1.0 - smoothstep(0.0, 21.0, dist);
	hg = hg * (0.45 + 0.55 * hg);
	if (materia > 0.5) {
		add *= 0.60;      // grafica nuova: la luce la fanno i fuochi veri; di quella finta resta il riverbero
		hg *= 0.55 + 0.35 * morb;
	}
	add += vec3(0.90, 0.83, 0.74) * hero_glow * hg * (0.6 + 0.4 * max(wn.y, 0.0)) * 2.3;
	if (lamp_cap > 0.0) {
		// i personaggi, gia' piu' chiari del resto, vicino alle fiamme diventavano macchie bianche: la somma delle luci
		// si avvicina al tetto senza superarlo (le tinte restano, e quando le luci sono deboli non cambia quasi nulla)
		float forte = max(add.r, max(add.g, add.b));
		if (forte > 0.001) {
			add *= lamp_cap * (1.0 - exp(-forte / lamp_cap)) / forte;
		}
	}
	float lum = 1.0 - smoothstep(fade_a * 0.45, fade_b, dist);
	float floor_l = floor_min + (1.0 - floor_min) * lum;   // il buio non e' mai totale: i colori restano leggibili anche lontano dalle luci
	if (materia > 0.5 && vcol.a < 0.99) {
		col = mix(col, dot(col, vec3(0.3, 0.59, 0.11)) * vec3(1.04, 1.06, 0.66), malato * 0.55) * (1.0 - 0.32 * malato);
	}
	ALBEDO = col * floor_l * lum_mix(lum);
	ROUGHNESS = mt_r;
	EMISSION = col * (vec3(em) + add * 0.62) * lum + col * 0.045 * (1.0 - smoothstep(fade_a * 0.5, fade_b, dist));
}


// le luci vere (il falo' e le fiamme piu' vicine). Stesso calcolo di quello standard del motore; con lamp_cap la somma
// che arriva sui personaggi ha lo stesso tetto delle luci simulate.
void light() {
	float avvolge = gamma_in < 1.5 && materia > 0.5 ? 0.6 * materia_morbida : 0.0;      // la luce gira attorno agli spigoli
	vec3 vicina = clamp((dot(NORMAL, LIGHT) + avvolge) / (1.0 + avvolge), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
	if (materia > 0.5) {      // vicino alla fiamma la luce satura invece di bruciare i colori
		vicina /= 1.0 + 0.30 * max(vicina.r, vicina.g);
	}
	vec3 arriva = DIFFUSE_LIGHT + vicina;
	if (lamp_cap > 0.0) {
		float forte = max(arriva.r, max(arriva.g, arriva.b));
		if (forte > lamp_cap) {
			arriva *= lamp_cap / forte;
		}
	}
	DIFFUSE_LIGHT = arriva;
}
