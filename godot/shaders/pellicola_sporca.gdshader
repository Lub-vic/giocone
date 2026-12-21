shader_type canvas_item;
// fotografia da film anni '80, senza grana ne righe (bocciate): aloni, colori slavati, contrasto, ombre verdastre, vignetta

uniform sampler2D schermo : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float vignetta : hint_range(0.0, 1.5) = 0.75;
uniform float colore : hint_range(0.0, 1.2) = 0.72;
uniform float alone : hint_range(0.0, 1.5) = 0.55;
uniform vec3 tinta_alone = vec3(1.35, 0.95, 0.7);      // colore degli aloni attorno alle luci
uniform float ingiallisci : hint_range(0.0, 1.0) = 1.0;      // quanto le luci forti virano al giallo

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 c = uv - 0.5;
	// i colori ai bordi non combaciano
	vec2 d = c * dot(c, c) * 0.008;
	vec3 col = vec3(textureLod(schermo, uv - d, 0.0).r, textureLod(schermo, uv, 0.0).g, textureLod(schermo, uv + d, 0.0).b);
	// aloni attorno alle luci
	vec3 sfoca = (textureLod(schermo, uv, 3.0).rgb + textureLod(schermo, uv, 4.5).rgb) * 0.5;
	col += max(sfoca - 0.34, vec3(0.0)) * tinta_alone * alone;
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(l), col, colore);
	// contrasto, ombre verdastre, luci ingiallite
	col = max((col - 0.36) * 1.2 + 0.35, vec3(0.0));
	col += vec3(0.008, 0.02, 0.014) * (1.0 - smoothstep(0.0, 0.5, l));
	col *= mix(vec3(1.0), mix(vec3(1.0), vec3(1.07, 1.0, 0.84), ingiallisci), smoothstep(0.25, 0.85, l));
	col *= 1.0 - smoothstep(0.22, 0.75, length(c * vec2(1.0, 0.9))) * vignetta;
	COLOR = vec4(col, 1.0);
}
