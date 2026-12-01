shader_type canvas_item;
// Orbe du sort chargé : une sphère de verre qui se remplit d'un liquide magique rose, ondulant, marqué des
// cercles du wax. Pleine, elle pulse et lance un halo. Le rectangle doit être un carré.

uniform float fill : hint_range(0.0, 1.0) = 0.0;   // niveau du liquide
uniform float full : hint_range(0.0, 1.0) = 0.0;   // 1 quand le sort chargé est prêt
uniform vec4 liquid_top : source_color = vec4(1.0, 0.62, 0.96, 1.0);
uniform vec4 liquid_deep : source_color = vec4(0.62, 0.10, 0.62, 1.0);
uniform vec4 rim : source_color = vec4(0.98, 0.84, 0.25, 1.0);
uniform vec4 glass : source_color = vec4(0.05, 0.03, 0.12, 1.0);

float disc(float d, float r, float aa) {
	return 1.0 - smoothstep(r - aa, r + aa, d);
}

// Pose une couche (couleur nc, opacité na) par-dessus (c, a).
void over(inout vec3 c, inout float a, vec3 nc, float na) {
	float oa = na + a * (1.0 - na);
	c = oa > 0.0001 ? (nc * na + c * a * (1.0 - na)) / oa : c;
	a = oa;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;          // de -1 à 1, y vers le bas
	float d = length(p);
	float aa = max(fwidth(d), 0.002);
	float pulse = 0.5 + 0.5 * sin(TIME * 6.0);
	float R = 0.74;                      // rayon de la sphère de verre
	vec3 c = vec3(0.0);
	float a = 0.0;

	// Halo quand l'orbe est pleine.
	float halo = smoothstep(1.0, R, d) * full * (0.3 + 0.35 * pulse);
	over(c, a, liquid_top.rgb, halo);

	// Cadre doré.
	float ring = disc(d, R + 0.085, aa) - disc(d, R, aa);
	vec3 rim_col = mix(rim.rgb, vec3(1.0), full * pulse * 0.6);
	over(c, a, rim_col, clamp(ring, 0.0, 1.0));

	// Verre : plus clair en haut à gauche.
	float inside = disc(d, R, aa);
	float lit = 0.75 + 0.5 * (1.0 - length(p - vec2(-0.3, -0.35)) * 0.8);
	over(c, a, glass.rgb * lit, inside * 0.94);

	// Liquide.
	float wave = sin(p.x * 7.0 + TIME * 2.6) * 0.03 * smoothstep(0.0, 0.08, fill) * (1.0 - 0.6 * full);
	float level = R - 2.0 * R * fill + wave;
	float liq = smoothstep(level - 0.012, level + 0.012, p.y) * disc(d, R - 0.02, aa) * step(0.001, fill);
	vec3 lc = mix(liquid_top.rgb, liquid_deep.rgb, clamp((p.y - level) / (1.1 * R), 0.0, 1.0));
	// Cercles de wax qui dérivent doucement dans le liquide.
	vec2 g = p * 3.4 + vec2(TIME * 0.05, 0.0);
	float row = floor(g.y);
	vec2 q = vec2(fract(g.x + mod(row, 2.0) * 0.5), fract(g.y)) - 0.5;
	float rd = length(q);
	float ringw = disc(rd, 0.3, 0.05) - disc(rd, 0.2, 0.05);
	lc += vec3(0.22, 0.12, 0.2) * ringw;
	lc *= 1.0 + 0.3 * full * pulse;
	// Trait lumineux à la surface.
	lc += vec3(0.35) * (1.0 - smoothstep(0.0, 0.035, abs(p.y - level)));
	over(c, a, lc, liq);

	// Ombre sur le bord et reflets.
	over(c, a, vec3(0.0), inside * smoothstep(0.45, R, d) * 0.4);
	float spec = disc(length((p - vec2(-0.33, -0.4)) * vec2(1.0, 1.9)), 0.17, 0.04);
	over(c, a, vec3(1.0), spec * 0.38 * inside);
	over(c, a, vec3(1.0), disc(length(p - vec2(-0.1, -0.56)), 0.04, 0.03) * 0.3 * inside);

	COLOR = vec4(c, a);
}
