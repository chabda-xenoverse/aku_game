shader_type spatial;
// Les étoiles (GFX-04) : points lumineux qui scintillent doucement. La couleur de chaque étoile vient de son
// instance (MultiMesh.use_colors) ; son rouge sert aussi de phase pour que toutes ne clignotent pas ensemble.
render_mode unshaded, fog_disabled, cull_disabled;

uniform float energy = 3.0;

void fragment() {
	float twinkle = 0.62 + 0.38 * sin(TIME * 2.0 + COLOR.r * 40.0 + COLOR.b * 17.0);
	ALBEDO = COLOR.rgb * energy * twinkle;
}
