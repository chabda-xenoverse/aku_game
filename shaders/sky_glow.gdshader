shader_type spatial;
// Dôme de lumière de la ville (GFX-04) : un grand quad additif orange-rose derrière la ligne des toits, qui monte
// en s'éteignant depuis l'horizon. Le brouillard est ignoré.
render_mode unshaded, blend_add, depth_draw_never, fog_disabled, cull_disabled;

uniform vec3 color : source_color = vec3(0.9, 0.35, 0.25);
uniform float energy = 0.5;

void fragment() {
	float up = clamp(UV.y, 0.0, 1.0);                                // 1 à l'horizon (bas du quad), 0 en haut
	float side = smoothstep(0.0, 0.25, 1.0 - abs(UV.x - 0.5) * 2.0);  // s'éteint aux deux bouts
	ALBEDO = color * energy;
	ALPHA = pow(up, 2.4) * side;
}
