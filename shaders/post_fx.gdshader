shader_type canvas_item;
// Post-traitement plein écran (GFX-02), posé sous le HUD et les menus : vignette, aberration chromatique légère,
// grain d'un 255e (contre les bandes du ciel, la précision des couleurs étant la plus basse en Compatibility),
// et de quoi piloter les effets de jeu par uniforms : bords rouges quand on est touchée (`damage`), flou radial de
// vitesse (`speed`), éclair blanc (`flash`), désaturation (`desaturate`), onde de choc qui tord l'image (`shock`).
// Ne marche pas en `--headless` (pas de rendu), mais en Compatibility comme en Forward+ dans une vraie fenêtre.

uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float vignette : hint_range(0.0, 1.0) = 0.35;
uniform float aberration = 0.009;            // 0,03 était trop fort, 0,014 (rapport) frange encore les fenêtres des bords : les bords des fenêtres se séparaient en rouge et bleu
uniform float damage = 0.0;                  // FX-02 : bords rouges
uniform float speed = 0.0;                   // FX-01 : flou radial (0 au repos)
uniform vec2 shock_center = vec2(0.5);       // FX-04 : centre de l'onde, en part de l'écran
uniform float shock = 0.0;                   // 0 = pas d'onde ; 0 à 1 : l'anneau s'étend
uniform float flash = 0.0;                   // éclair blanc, 0 à 1
uniform float desaturate = 0.0;              // 0 = couleurs normales, 1 = gris
uniform float grain = 1.0;                   // 1 = grain actif, 0 = coupé

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - 0.5;
	float r2 = dot(d, d);
	if (shock > 0.0) {
		vec2 sd = uv - shock_center;
		float sr = length(sd);
		float front = shock * 0.8;
		float band = smoothstep(0.14, 0.0, abs(sr - front));
		uv += normalize(sd + vec2(0.0001)) * sin((sr - front) * 40.0) * 0.012 * (1.0 - shock) * band;
	}
	vec2 off = d * r2 * aberration;
	vec3 c = vec3(texture(screen, uv + off).r, texture(screen, uv).g, texture(screen, uv - off).b);
	if (speed > 0.001) {
		vec3 acc = c;
		for (int i = 1; i < 6; i++) {
			acc += texture(screen, uv - d * (speed * 0.012 * float(i))).rgb;
		}
		c = acc / 6.0;
	}
	float v = smoothstep(0.18, 0.62, r2);
	c *= 1.0 - v * vignette;
	c = mix(c, vec3(0.9, 0.1, 0.08), v * damage);
	float grey = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(grey), desaturate);
	c = mix(c, vec3(1.0), flash);
	c += (hash(FRAGCOORD.xy + TIME) - 0.5) / 255.0 * grain;
	COLOR = vec4(c, 1.0);
}
