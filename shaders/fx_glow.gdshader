shader_type spatial;
// Lueur douce, toujours tournée vers la caméra : éclair de tir, étincelles, braises, halo des sorts.
// S'additionne à l'image (blend_add), ignore le brouillard. Sert aussi pour les particules (couleur par particule).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.7, 0.3, 1.0);
uniform float energy = 3.0;     // au-dessus de 1 : la lueur (bloom) s'en empare
uniform float falloff = 2.0;    // plus grand = point plus serré
uniform float core = 0.0;       // 0 à 1 : un cœur blanc au centre

varying vec4 vcol;

void vertex() {
	vcol = COLOR;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
			vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
			vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
			vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
			vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	float a = pow(clamp(1.0 - d, 0.0, 1.0), falloff);
	vec4 c = color * vcol;
	vec3 rgb = mix(c.rgb, vec3(1.0), core * a * a);
	ALBEDO = rgb * energy;
	ALPHA = a * c.a;
}
