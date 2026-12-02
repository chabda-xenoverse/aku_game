shader_type canvas_item;
// Le balayage de wax entre deux niveaux (HUD-07) : une large bande de cercles de wax traverse l'écran de gauche à droite.
// `progress` va de 0 (hors écran à gauche) à 1 (sorti à droite). Mêmes couleurs que la robe de la sorcière.

uniform float progress = 0.0;
uniform vec2 rect_size = vec2(1280.0, 720.0);
uniform vec3 base : source_color = vec3(0.04, 0.30, 0.40);
uniform vec3 ring_a : source_color = vec3(0.95, 0.55, 0.08);
uniform vec3 ring_b : source_color = vec3(0.98, 0.84, 0.25);
uniform vec3 ring_c : source_color = vec3(0.82, 0.10, 0.14);

void fragment() {
	vec2 p = UV * rect_size;
	float band = rect_size.x * 0.26;
	float x0 = progress * (rect_size.x + band) - band;
	float inside = step(x0, p.x) * step(p.x, x0 + band);
	float edge = smoothstep(0.0, 18.0, p.x - x0) * smoothstep(0.0, 18.0, x0 + band - p.x);
	vec2 cell = vec2(60.0);
	float row = floor(p.y / cell.y);
	vec2 q = vec2(mod(p.x + mod(row, 2.0) * cell.x * 0.5, cell.x), mod(p.y, cell.y)) - cell * 0.5;
	float d = length(q) / (cell.x * 0.5);
	vec3 col = base;
	col = mix(col, ring_c, step(d, 0.88));
	col = mix(col, ring_b, step(d, 0.70));
	col = mix(col, ring_a, step(d, 0.50));
	col = mix(col, base, step(d, 0.24));
	COLOR = vec4(col, inside * edge);
}
