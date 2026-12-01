shader_type spatial;
// Contour de la sorcière (SOR-02) : une deuxième passe (`next_pass` du matériau) qui redessine le modèle, face arrière
// seulement, légèrement gonflé le long des normales. Le gonflement se fait à l'écran, en pixels : il ne dépend ni
// de l'échelle du modèle (les squelettes FBX sont à l'échelle x100 puis x0,376) ni de la distance.
// Sert à détacher le chapeau, les épaules et les cheveux sombres des façades sombres.
render_mode cull_front, unshaded, fog_disabled;

uniform vec4 line_color : source_color = vec4(1.0, 0.85, 0.55, 1.0);
uniform float width_px = 1.4;     // épaisseur à 720 px de haut ; elle suit la hauteur de la fenêtre

void vertex() {
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	vec3 n = normalize(mat3(MODELVIEW_MATRIX) * NORMAL);
	vec2 dir = normalize(n.xy + vec2(0.00001));
	clip.xy += dir * (width_px * VIEWPORT_SIZE.y / 720.0) * 2.0 / VIEWPORT_SIZE * clip.w;
	POSITION = clip;
}

void fragment() {
	ALBEDO = line_color.rgb;
}
