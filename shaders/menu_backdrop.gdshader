shader_type canvas_item;
// Voile de nuit derrière le menu : plus sombre sur les bords, plus clair au centre pour laisser voir la ville,
// avec de petites lueurs (lucioles, lanternes de rue) qui montent doucement. Aucune image : tout est calculé ici.

uniform vec4 tint : source_color = vec4(0.03, 0.01, 0.08, 1.0);        // couleur du voile
uniform float center_alpha = 0.50;                                    // opacité du voile au centre
uniform float edge_alpha = 0.86;                                      // opacité sur les bords
uniform vec4 glow_a : source_color = vec4(0.98, 0.84, 0.25, 1.0);     // lueur jaune
uniform vec4 glow_b : source_color = vec4(0.95, 0.55, 0.08, 1.0);     // lueur orange
uniform float glow_amount = 1.0;                                      // 0 = aucune lueur
uniform float rise = 0.03;                                            // vitesse de montée des lueurs

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// Une couche de lueurs : une case sur cinq environ contient une petite lumière qui se balance et scintille.
vec4 glows(vec2 uv, float aspect, float cells, float speed, float seed) {
	vec2 q = vec2(uv.x * cells * aspect, uv.y * cells);
	q.y += TIME * speed * cells;                       // le motif défile vers le haut de l'écran
	vec2 id = floor(q);
	vec2 f = fract(q);
	float h = hash(id + seed);
	if (h < 0.8) {
		return vec4(0.0);
	}
	float h2 = hash(id + seed + 7.0);
	vec2 pos = vec2(0.5 + sin(TIME * 0.7 + h * 40.0) * 0.12, 0.35 + h2 * 0.3);
	float d = length(f - pos);
	float twinkle = 0.5 + 0.5 * sin(TIME * (0.8 + h2 * 1.4) + h * 60.0);
	float core = 1.0 - smoothstep(0.0, 0.07, d);              // (smoothstep demande edge0 < edge1)
	float halo = (1.0 - smoothstep(0.0, 0.22, d)) * 0.22;
	vec3 col = mix(glow_a.rgb, glow_b.rgb, step(0.9, h2 * 0.5 + h * 0.5));
	float a = (core + halo) * twinkle;
	return vec4(col * a, a);                            // couleur pré-multipliée : on peut additionner les couches
}

void fragment() {
	vec2 p = UV - 0.5;
	float vig = smoothstep(0.16, 0.8, length(p * vec2(1.0, 1.25)));
	float veil = mix(center_alpha, edge_alpha, vig);

	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;   // largeur / hauteur de la fenêtre
	vec4 g = glows(UV, aspect, 9.0, rise, 1.0) * 0.9
		+ glows(UV, aspect, 14.0, rise * 1.6, 5.0) * 0.7
		+ glows(UV, aspect, 22.0, rise * 2.4, 11.0) * 0.55;
	float e = clamp(g.a * glow_amount, 0.0, 1.0);

	COLOR = vec4(mix(tint.rgb, g.rgb / max(g.a, 0.001), e), max(veil, e * 0.9));
}
