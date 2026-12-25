shader_type spatial;
render_mode unshaded, cull_disabled;
// Cinta de luces en los bordes de cada piso: los colores del club corriendo.
uniform vec3 c1 : source_color; uniform vec3 c2 : source_color; uniform float brillo = 1.0; uniform float euforia;
void fragment() {
	float x = UV.x / 9.0 - TIME * (0.06 + euforia * 0.35);
	float k = step(0.72, fract(x + UV.y * 0.12));
	float punta = step(0.9, fract(x * 1.0 + 0.25));
	vec3 c = mix(c1, c2, max(k, punta));
	ALBEDO = c * brillo * (0.92 + 0.08 * step(0.5, fract(UV.x * 6.0)));
}
