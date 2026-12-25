shader_type canvas_item;
// Cinta que vuelve: líneas, colores corridos y franjas que se deslizan.
uniform sampler2D pantalla : hint_screen_texture, repeat_disable, filter_linear;
float ruido(float n) { return fract(sin(n * 91.3) * 43758.5); }
void fragment() {
	vec2 p = SCREEN_UV;
	float franja = smoothstep(0.06, 0.0, abs(fract(p.y - TIME * 0.9) - 0.5)) + smoothstep(0.03, 0.0, abs(fract(p.y * 1.3 + TIME * 0.6) - 0.5));
	float salto = (ruido(floor(p.y * 90.0) + floor(TIME * 24.0) * 7.0) - 0.5);
	p.x += salto * (0.004 + 0.035 * franja);
	vec3 c = vec3(texture(pantalla, p + vec2(0.005, 0.0)).r, texture(pantalla, p).g, texture(pantalla, p - vec2(0.005, 0.0)).b);
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.45) * vec3(0.92, 0.98, 1.1);
	c *= 0.86 + 0.14 * sin(SCREEN_UV.y * 1100.0);
	c += franja * 0.14 * step(0.45, ruido(floor(p.y * 260.0) + floor(p.x * 60.0) + floor(TIME * 30.0)));
	COLOR = vec4(c, 1.0);
}
