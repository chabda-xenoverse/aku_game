shader_type spatial;
// Trait de vitesse (FX-01) : une fine barre allongée selon Z, additive, qui s'efface à ses deux bouts.
// Posée sur un MultiMesh de boîtes de 1 m ; `amount` (0 à 1) dit combien on les voit (0 = invisibles).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

uniform vec3 color : source_color = vec3(0.72, 0.8, 1.0);
uniform float amount = 0.0;

varying float along;

void vertex() {
	along = VERTEX.z + 0.5;     // 0 à un bout de la boîte, 1 à l'autre
}

void fragment() {
	ALBEDO = color * 1.4;
	ALPHA = amount * 0.24 * smoothstep(0.0, 0.45, along) * (1.0 - smoothstep(0.85, 1.0, along));
}
