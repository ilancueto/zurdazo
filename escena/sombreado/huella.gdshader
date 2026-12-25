shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, fog_disabled, shadows_disabled;
// Sombra de contacto bajo cada jugador. De noche, además, las que hacen las otras torres de luz.
global uniform vec4 contraluz_g; // a: 1 de noche
uniform float alza; // cuánto se despegó del piso, en metros
float larga(vec2 q, vec2 d) {
	float s = dot(q, d), t = abs(dot(q, vec2(-d.y, d.x)));
	float ancho = 0.13 + 0.05 * s;
	return smoothstep(ancho, ancho * 0.25, t) * smoothstep(-0.12, 0.1, s) * smoothstep(1.75, 0.2, s);
}
void fragment() {
	vec2 q = (UV - 0.5) * 4.0;
	float a = smoothstep(0.5 + alza * 0.3, 0.05, length(q)) * 0.5 / (1.0 + alza * 2.5);
	float n = contraluz_g.a / (1.0 + alza * 2.0);
	a = 1.0 - (1.0 - a) * (1.0 - 0.3 * n * larga(q, normalize(vec2(0.75, 0.66)))) * (1.0 - 0.26 * n * larga(q, normalize(vec2(-0.7, 0.71)))) * (1.0 - 0.2 * n * larga(q, normalize(vec2(-0.6, -0.8))));
	ALBEDO = mix(vec3(1.0), vec3(0.12, 0.16, 0.14), a);
}
