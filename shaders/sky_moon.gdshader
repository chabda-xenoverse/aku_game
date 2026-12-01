shader_type spatial;
// La lune (GFX-04) : un disque clair avec quelques « mers » plus sombres, au lieu d'un aplat blanc.
// Les motifs viennent d'un bruit à deux octaves calculé sur la direction du point de la sphère : rien à charger.
render_mode unshaded, fog_disabled;

uniform vec3 light_color : source_color = vec3(0.95, 0.95, 0.88);
uniform vec3 sea_color : source_color = vec3(0.50, 0.55, 0.66);
uniform float energy = 1.1;      // un peu au-dessus de 1 : le bloom s'en empare, mais les « mers » restent visibles

varying vec3 dir;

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
	dir = normalize(VERTEX);
}

void fragment() {
	float n = vnoise(dir * 2.6 + vec3(3.0)) * 0.65 + vnoise(dir * 6.0) * 0.35;
	float sea = smoothstep(0.50, 0.66, n);
	ALBEDO = mix(light_color, sea_color, sea * 0.75) * energy;
}
