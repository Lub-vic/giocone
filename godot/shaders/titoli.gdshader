shader_type canvas_item;
// Le scritte in cromo delle schermate di titolo (w3d_titles.gd): il testo si disegna in magenta puro e qui prende il
// colore del logo del gioco, celeste in alto, rosa al centro, pesca in basso, lungo la sua altezza.
// "slots": per ogni scritta, dove sta in altezza sullo schermo (0 alto, 1 basso): x = cima, y = fondo.

uniform vec4 slots[8];
uniform int n_slots = 0;

vec3 chrome(float k) {
	k = clamp(k, 0.0, 1.0);
	if (k < 0.42) {
		return mix(vec3(0.96, 0.98, 1.0), vec3(0.50, 0.77, 1.0), k / 0.42);
	}
	if (k < 0.50) {
		return mix(vec3(0.50, 0.77, 1.0), vec3(1.0), (k - 0.42) / 0.08);
	}
	if (k < 0.56) {
		return mix(vec3(1.0), vec3(1.0, 0.61, 0.82), (k - 0.50) / 0.06);
	}
	return mix(vec3(1.0, 0.61, 0.82), vec3(1.0, 0.84, 0.60), (k - 0.56) / 0.44);
}

void fragment() {
	vec4 c = COLOR * texture(TEXTURE, UV);
	float close = distance(c.rgb, vec3(1.0, 0.0, 1.0));
	if (c.a > 0.01 && close < 0.5) {
		for (int i = 0; i < 8; i++) {
			if (i < n_slots && SCREEN_UV.y >= slots[i].x && SCREEN_UV.y <= slots[i].y) {
				float k = (SCREEN_UV.y - slots[i].x) / max(slots[i].y - slots[i].x, 0.0001);
				c.rgb = mix(c.rgb, chrome(k), 1.0 - close / 0.5);
			}
		}
	}
	COLOR = c;
}
