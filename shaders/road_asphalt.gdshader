shader_type spatial;
// Asphalte (GFX-05b) : le même gris très sombre qu'avant, légèrement bleuté, avec un bruit doux pour casser l'aplat.
// Le bruit défile avec la ville (`scroll`, mis à jour par City) : sans cela la chaussée paraîtrait immobile.
render_mode diffuse_burley;

uniform vec3 base : source_color = vec3(0.115, 0.12, 0.14);   // un peu plus clair que l'ancien 0,09 : l'ombre de la sorcière doit s'y lire
uniform float scroll = 0.0;

varying vec2 wp;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	vec4 w = MODEL_MATRIX * vec4(VERTEX, 1.0);
	wp = vec2(w.x, w.z);
}

void fragment() {
	vec2 q = vec2(wp.x, wp.y - scroll);
	float n = vnoise(q * 0.9) * 0.6 + vnoise(q * 2.3) * 0.4;
	ALBEDO = base * (0.88 + 0.24 * n);
	ROUGHNESS = 0.9;
}
