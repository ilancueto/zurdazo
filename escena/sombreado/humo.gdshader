shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Bocanada de bengala. COLOR: color y opacidad de la partícula. INSTANCE_CUSTOM.x: giro.
uniform sampler2D nubes : filter_linear_mipmap, repeat_enable;
uniform float luz = 1.0;
varying float dado;
void vertex() {
	float g = INSTANCE_CUSTOM.x;
	dado = fract(float(INSTANCE_ID) * 0.37);
	float tam = length(MODEL_MATRIX[0].xyz);
	vec2 q = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * VERTEX.xy * tam;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX = vec3(q, 0.0);
}
void fragment() {
	vec2 q = UV - 0.5;
	float n = texture(nubes, UV * 0.34 + vec2(dado, dado * 2.3)).r;
	float a = smoothstep(0.5, 0.08, length(q) + (0.5 - n) * 0.32);
	ALBEDO = COLOR.rgb * luz * (0.72 + 0.55 * n - 0.25 * q.y);
	ALPHA = a * COLOR.a;
}
