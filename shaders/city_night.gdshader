shader_type spatial;
// Bâtiment de nuit : la texture d'origine, plus des fenêtres qui brillent là où le masque est clair.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D window_mask : source_color, filter_linear_mipmap;
uniform float window_energy = 2.0;   // plus fort que l'ancien 1,6 : les façades ont été assombries

void fragment() {
	// Les façades KayKit sont très claires et saturées : on les assombrit et on les bleuit pour la nuit.
	ALBEDO = texture(albedo_tex, UV).rgb * vec3(0.78, 0.82, 0.95);
	ROUGHNESS = 0.6;
	EMISSION = texture(window_mask, UV).rgb * window_energy;
}
