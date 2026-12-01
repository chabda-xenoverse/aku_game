shader_type spatial;
// Lumière de rue au sol (GFX-05) : une flaque chaude sous chaque lampadaire, plus un reflet allongé vers la caméra
// (la chaussée de nuit renvoie les lampes en traînées). Additif, à plat, sans brouillard.
// Une « route mouillée » par simple spéculaire ne se voit pas en Compatibility : on triche avec ce quad.
render_mode unshaded, blend_add, depth_draw_never, fog_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.6, 0.25);
uniform vec2 quad_size = vec2(7.0, 13.0);    // mètres : x en travers de la route, y le long de la route (vers +Z = la caméra)
uniform float lamp_y = -1.0;                 // où est le pied du lampadaire dans le quad (mètres, depuis le centre)

void fragment() {
	vec2 m = (UV - vec2(0.5)) * quad_size;
	vec2 p = vec2(m.x, m.y - lamp_y);                                  // par rapport au pied du lampadaire
	float d = length(vec2(p.x / 3.2, p.y / 5.5));
	float pool = pow(clamp(1.0 - d, 0.0, 1.0), 2.0) * 0.5;
	float streak = exp(-pow(p.x / 0.35, 2.0)) * smoothstep(-0.5, 0.8, p.y) * smoothstep(6.5, 1.0, p.y) * 0.26;
	ALBEDO = color * 1.6;
	ALPHA = clamp(pool + streak, 0.0, 1.0);
}
