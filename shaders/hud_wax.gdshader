shader_type canvas_item;
// Bande de wax pour les cadres du HUD : les cercles concentriques de la robe de la sorcière
// (shaders/wax.gdshader), en 2D. Les rangées sont décalées d'un demi-motif comme sur le tissu.

uniform vec2 rect_size = vec2(100.0, 12.0);   // taille du rectangle en pixels (mise à jour par HudWax)
uniform float cell = 12.0;                    // taille d'un motif en pixels
uniform vec4 base : source_color = vec4(0.04, 0.30, 0.40, 1.0);
uniform vec4 ring_a : source_color = vec4(0.95, 0.55, 0.08, 1.0);
uniform vec4 ring_b : source_color = vec4(0.98, 0.84, 0.25, 1.0);
uniform vec4 ring_c : source_color = vec4(0.82, 0.10, 0.14, 1.0);
uniform float shade = 0.0;                    // 0 à 1 : assombrit la bande (par exemple quand le boss est presque vaincu)

float disc(float d, float r, float aa) {
	return 1.0 - smoothstep(r - aa, r + aa, d);
}

void fragment() {
	vec2 p = UV * rect_size / cell;
	float row = floor(p.y);
	vec2 q = vec2(fract(p.x + mod(row, 2.0) * 0.5), fract(p.y)) - 0.5;
	float d = length(q);
	float aa = max(fwidth(d), 0.001);
	vec3 col = base.rgb;
	col = mix(col, ring_c.rgb, disc(d, 0.46, aa));
	col = mix(col, ring_b.rgb, disc(d, 0.36, aa));
	col = mix(col, ring_a.rgb, disc(d, 0.25, aa));
	col = mix(col, base.rgb, disc(d, 0.12, aa));
	col *= 1.0 - 0.5 * shade;
	COLOR = vec4(col, 1.0);
}
