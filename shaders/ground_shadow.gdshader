shader_type spatial;
// Tache d'ombre sous la sorcière (GFX-03) : une ellipse sombre et douce posée sur la chaussée, pour lire l'altitude.
// Pas de Decal (non pris en charge en Compatibility) : un simple quad à plat, mélangé, qui n'écrit pas la profondeur.
render_mode unshaded, blend_mix, depth_draw_never, fog_disabled, cull_disabled;

uniform float strength = 0.55;   // opacité au centre (baisse quand la sorcière monte)

void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	ALBEDO = vec3(0.0);
	ALPHA = smoothstep(1.0, 0.2, d) * strength;
}
