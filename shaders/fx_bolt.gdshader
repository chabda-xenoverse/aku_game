shader_type spatial;
// Flamme d'un sort : une goutte de feu qui vibre, blanche et chaude au cœur, orange puis rouge sur les bords,
// avec une traîne qui s'effiloche derrière. La tête est vers -Z (le sens du tir) ; `stretch` à 0 : une boule.
render_mode unshaded, blend_add, depth_draw_never, cull_back, fog_disabled;

uniform vec3 hot : source_color = vec3(1.0, 0.95, 0.7);
uniform vec3 mid : source_color = vec3(1.0, 0.55, 0.1);
uniform vec3 cold : source_color = vec3(0.8, 0.1, 0.05);
uniform float energy = 3.5;
uniform float speed = 6.0;
uniform float stretch = 1.0;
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
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);   // plein de face, doux sur les bords
	float tail = smoothstep(-0.5, 1.0, lp.z) * stretch;                       // 0 à la tête, 1 au bout de la traîne
	float n = fbm(vec3(lp.xy * 2.4, lp.z * 1.5 + TIME * speed) + vec3(seed));
	float heat = facing * (1.0 - tail * 0.5) * (0.55 + n * 0.8);
	vec3 col = mix(cold, mid, smoothstep(0.05, 0.45, heat));
	col = mix(col, hot, smoothstep(0.45, 0.95, heat));
	ALBEDO = col * energy * (0.3 + heat * 0.7);
	ALPHA = clamp(heat * 1.6, 0.0, 1.0);
}
