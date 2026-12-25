shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_disabled;
// Pelo en capas: cada capa muestra sólo las hebras que llegan a esa altura. UV + UV2.x: raíz; UV2.y: altura 0..1.
// COLOR.r: densidad; COLOR.g: pieza maciza (rodete, vincha).
uniform vec3 tono : source_color;
uniform float hebra = 640.0;
uniform float rizo;
float hash(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
void fragment() {
	vec3 r = vec3(UV, UV2.x);
	float h = UV2.y;
	vec3 g = r * hebra;
	if (rizo > 0.0) g += rizo * vec3(sin(h * 9.0 + r.y * 190.0), cos(h * 9.0 + r.x * 190.0), sin(h * 7.0)) * 0.55;
	float a = hash(floor(g));
	float mechon = hash(floor(g / 5.0) + 3.0);
	if (COLOR.g < 0.5) {
		float llega = COLOR.r * (0.45 + 0.55 * a) * (0.8 + 0.2 * mechon);
		if (COLOR.r < 0.02 || h > llega || a > COLOR.r * 1.3 + 0.1) discard;
	} else h = 0.8;
	ALBEDO = tono * (0.38 + 0.72 * h) * (0.72 + 0.36 * a + 0.2 * mechon) + 0.006;
	ROUGHNESS = 0.5;
	SPECULAR = 0.35;
}
