shader_type spatial;
// Onde de choc : un anneau lumineux qui grandit et s'efface. `progress` va de 0 à 1.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.8, 0.5, 1.0);
uniform float energy = 3.0;
uniform float progress = 0.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
			vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
			vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
			vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
			vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	float r = mix(0.05, 0.95, 1.0 - pow(1.0 - progress, 2.5));   // part vite, ralentit
	float w = mix(0.10, 0.012, progress);
	float ring = smoothstep(w, 0.0, abs(d - r));
	ALBEDO = color.rgb * energy;
	ALPHA = ring * (1.0 - progress) * color.a;
}
