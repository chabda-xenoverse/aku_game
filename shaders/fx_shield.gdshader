shader_type spatial;
// Bulle de bouclier : un liseré brillant sur les bords (Fresnel) et de l'énergie qui circule dedans.
render_mode unshaded, blend_add, depth_draw_never, cull_back, fog_disabled;

uniform vec3 color : source_color = vec3(0.45, 0.6, 1.0);
uniform float energy = 2.5;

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

void vertex() {
	lp = VERTEX;
}

void fragment() {
	float facing = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float fres = pow(1.0 - facing, 2.4);
	float n = vnoise(lp * 3.0 + vec3(0.0, TIME * 1.1, TIME * 0.5));
	float veins = smoothstep(0.55, 0.8, n);
	float a = fres * 0.85 + veins * 0.18 + 0.04;
	ALBEDO = mix(color, vec3(1.0), fres * 0.55) * energy;
	ALPHA = clamp(a, 0.0, 1.0);
}
