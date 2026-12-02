shader_type canvas_item;
// I raggi dietro ai due contendenti dello schermo diviso (w3d_titles.gd): si vedono solo nella propria meta'
// (side 0 sinistra, 1 destra, divise dalla diagonale) e spariscono dove sta la sagoma del contendente.

uniform sampler2D mask : filter_linear, repeat_disable;
uniform float side = 0.0;

void fragment() {
	float edge = 0.58 - 0.16 * SCREEN_UV.y;
	float right = step(edge, SCREEN_UV.x);
	if (abs(right - side) > 0.5) {
		discard;
	}
	float m = texture(mask, SCREEN_UV).a;
	COLOR.a *= 1.0 - smoothstep(0.05, 0.5, m);
}
