// Quanta luce resta alla stanza VR (vr_buio: 0 accesa, 1 spenta). Il tavolo, cio' che sta sul bordo e il cartellone non si spengono.
global uniform float vr_buio;
float resta(vec3 p) {      // p in metri nella stanza
	vec2 a = abs(p.xz - vec2(0.0, -0.05));
	float t = 1.0 - smoothstep(0.0, 0.06, max(a.x - 1.02, a.y - 0.78));
	t *= smoothstep(0.30, 0.66, p.y) * (1.0 - smoothstep(1.95, 2.1, p.y));
	return mix(1.0 - vr_buio, 1.0, t);
}
