shader_type canvas_item;
// Bande de wax pour le haut et le bas du menu : deux rangées de cercles concentriques décalées, comme sur un pagne
// (c'est le même dessin que sur la robe de la sorcière, shaders/wax.gdshader). Elle glisse très lentement.
// Au bord intérieur, un filet de trois couleurs (vert, jaune, rouge), en clin d'œil au drapeau du Bénin.

uniform vec2 rect_size = vec2(1280.0, 44.0);   // taille de la bande, en pixels de l'interface (réglée par menu.gd)
uniform float cell = 22.0;                      // taille d'un motif
uniform float scroll = 5.0;                     // vitesse de défilement, en pixels par seconde
uniform float darken = 0.62;                    // 1 = couleurs pleines ; moins = plus sombre (pour ne pas voler la vedette)
uniform bool rule_at_bottom = true;             // filet tricolore en bas de la bande (bande du haut) ou en haut (bande du bas)

uniform vec3 base : source_color = vec3(0.04, 0.30, 0.40);
uniform vec3 ring_a : source_color = vec3(0.95, 0.55, 0.08);
uniform vec3 ring_b : source_color = vec3(0.98, 0.84, 0.25);
uniform vec3 ring_c : source_color = vec3(0.82, 0.10, 0.14);
uniform vec3 flag_green : source_color = vec3(0.0, 0.533, 0.314);
uniform vec3 flag_yellow : source_color = vec3(0.988, 0.824, 0.059);
uniform vec3 flag_red : source_color = vec3(0.914, 0.035, 0.161);

void fragment() {
	vec2 px = UV * rect_size;
	vec2 p = vec2(px.x + TIME * scroll, px.y) / cell;
	float row = floor(p.y);
	vec2 q = vec2(fract(p.x + mod(row, 2.0) * 0.5), fract(p.y)) - 0.5;
	float d = length(q);
	vec3 col = base;
	col = mix(col, ring_c, step(d, 0.44));
	col = mix(col, ring_b, step(d, 0.35));
	col = mix(col, ring_a, step(d, 0.25));
	col = mix(col, base, step(d, 0.12));
	col *= darken;

	// Filet tricolore (6 px) au bord intérieur, avec un liseré sombre de 2 px de chaque côté.
	float from_edge = rule_at_bottom ? rect_size.y - px.y : px.y;
	if (from_edge < 10.0) {
		float third = floor(UV.x * 3.0);
		vec3 flag = third < 1.0 ? flag_green : (third < 2.0 ? flag_yellow : flag_red);
		col = (from_edge >= 2.0 && from_edge < 8.0) ? flag : vec3(0.03, 0.01, 0.06);
	}
	COLOR = vec4(col, 0.96);
}
