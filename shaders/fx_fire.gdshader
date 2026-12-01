shader_type spatial;
// Boule de feu d'une explosion : bouillonne, puis se dissout en bordure (`progress` de 0 à 1) en passant
// du blanc chaud au rouge sombre.
render_mode unshaded, blend_add, depth_draw_never, cull_back, fog_disabled;

uniform vec3 hot : source_color = vec3(1.0, 0.95, 0.8);
uniform vec3 mid : source_color = vec3(1.0, 0.5, 0.1);
uniform vec3 cold : source_color = vec3(0.4, 0.05, 0.03);
uniform float energy = 3.0;
uniform float progress = 0.0;
uniform float seed = 0.0;

varying vec3 lp;

float hash13(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash13(i + vec3(0, 0, 0)), hash13(i + vec3(1, 0, 0)), f.x),
			mix(hash13(i + vec3(0, 1, 0)), hash13(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash13(i + vec3(0, 0, 1)), hash13(i + vec3(1, 0, 1)), f.x),
			mix(hash13(i + vec3(0, 1, 1)), hash13(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float fbm(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p *= 2.02;
		a *= 0.5;
	}
	return v;
}

void vertex() {
	lp = VERTEX;
}

void fragment() {
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float n = fbm(normalize(lp) * 2.6 + vec3(0.0, -TIME * 1.6, 0.0) + vec3(seed));
	float edge = n + facing * 0.6 - progress * 1.15 - 0.15;
	float heat = clamp(edge * 1.6, 0.0, 1.0) * (1.0 - progress * 0.55);
	vec3 col = mix(cold, mid, smoothstep(0.0, 0.5, heat));
	col = mix(col, hot, smoothstep(0.75, 1.0, heat));
	ALBEDO = col * energy * (0.3 + heat);
	ALPHA = smoothstep(0.0, 0.2, edge) * (1.0 - progress * progress);
}
