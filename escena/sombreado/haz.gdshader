shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// El haz de una torre de luz en el aire húmedo. UV.y: 0 en el foco, 1 en el piso.
uniform float fuerza = 0.085;
void fragment() {
	float canto = abs(dot(normalize(NORMAL), VIEW));
	ALBEDO = vec3(0.72, 0.84, 1.0) * fuerza * pow(canto, 1.6) * pow(1.0 - UV.y, 1.7);
}
