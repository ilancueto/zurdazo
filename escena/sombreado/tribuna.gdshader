shader_type spatial;
render_mode unshaded, cull_disabled;
// Una grada entera en una sola superficie: escalones, pasillos, butacas y la gente pintada butaca por butaca.
// UV.x: metros a lo largo. UV.y: fila. UV2.x: metros de altura desde el borde (para la sombra del techo). UV2.y: filas con figuras sueltas (entero) y azar del piso (decimal).
uniform sampler2D plancha : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 c1 : source_color; uniform vec3 c2 : source_color;
uniform vec3 v1 : source_color; uniform vec3 v2 : source_color; // la visita, en su sector
uniform vec3 cemento : source_color; uniform vec3 luz : source_color = vec3(1.0);
uniform float fotos; uniform float lleno = 0.9; uniform float euforia; uniform float aliento;
uniform float sombra = 0.0; // 1 con techo
uniform float ancho_sueltas = 30.0; // atrás del arco la gente son figuras aparte: las primeras filas, que vienen en UV2.y
uniform vec4 visita = vec4(0.0); // sector: z desde, z hasta, lado (signo de x), 1 si hay
varying vec3 mundo;
float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = vec2(UV.x / 0.62, UV.y);
	vec2 celda = floor(q), u = fract(q);
	float px = max(fwidth(q.x), fwidth(q.y));
	float lejos = smoothstep(0.55, 2.2, px);
	float a = azar(celda + floor(fract(UV2.y) * 97.0)), b = azar(celda * 1.7 + 3.1);
	float pasillo = step(abs(mod(UV.x + 5.5, 13.0) - 5.5), 0.62);
	// Escalón: la contrahuella más oscura.
	vec3 piso = cemento * mix(0.82 + 0.22 * smoothstep(0.0, 0.3, u.y) - 0.25 * smoothstep(0.86, 1.0, u.y), 0.92, lejos);
	vec3 butaca = mix(c1, c2, step(0.5, fract(UV.x / 26.0))) * 0.7;
	piso = mix(piso, butaca, (1.0 - pasillo) * mix(step(0.12, u.x) * step(u.x, 0.88) * step(0.35, u.y), 0.6, lejos) * 0.75);
	piso = mix(piso, vec3(0.78, 0.76, 0.66), pasillo * mix(step(0.8, u.y), 0.25, lejos) * 0.7);
	bool de_visita = visita.w > 0.5 && mundo.x * visita.z > 30.0 && mundo.z > visita.x && mundo.z < visita.y;
	vec3 k1 = de_visita ? v1 : c1, k2 = de_visita ? v2 : c2;
	vec3 tono = b < 0.42 ? k1 : (b < 0.68 ? k2 : (b < 0.84 ? vec3(0.86, 0.84, 0.78) : (b < 0.93 ? vec3(0.1, 0.12, 0.18) : vec3(0.35, 0.14, 0.09))));
	float hay = step(a, lleno) * (1.0 - pasillo);
	float pintada = hay;
	if (mundo.z < 0.0 && abs(mundo.x) < ancho_sueltas && UV.y < floor(UV2.y)) pintada = 0.0;
	piso *= 1.0 - 0.55 * hay; // entre la gente casi no entra luz
	hay = pintada;
	float anima = max(euforia, aliento * step(0.4, a));
	float salto = abs(sin(TIME * 3.61 + b * 0.9)) * anima;
	float brazos = step(0.35 + 0.4 * a, anima);
	vec2 w = vec2(u.x * 0.42 + 0.29, mix(0.60, brazos > 0.5 ? 0.02 : 0.14, clamp(1.0 - u.y + 0.0, 0.0, 1.0)));
	w.y = mix(0.60, brazos > 0.5 ? 0.04 : 0.16, u.y) + salto * 0.10;
	if (fract(b * 31.0) > 0.5) w.x = 1.0 - w.x;
	vec2 t = (vec2(floor(fract(a * 57.0) * 8.0), brazos) + clamp(w, 0.01, 0.99)) / vec2(8.0, 4.0);
	float nivel = clamp(log2(max(px * 100.0, 1.0)), 0.0, 4.0);
	vec4 g = textureLod(plancha, t, nivel);
	float m = textureLod(plancha, t + vec2(0.0, 0.5), nivel).r;
	vec3 persona = mix(g.rgb, g.rgb * tono * 1.05, m) * (0.82 + 0.3 * fract(a * 9.1));
	float cubre = smoothstep(0.35, 0.6, g.a) * hay;
	// De lejos cada butaca es apenas un punto del color de la remera, con la piel arriba.
	vec3 punto = mix(tono * 0.92, vec3(0.6, 0.42, 0.32), 0.18) * (0.75 + 0.5 * fract(a * 9.1)) * (1.0 + 0.12 * salto);
	vec3 medio = (k1 * 0.42 + k2 * 0.26 + vec3(0.2)) * 0.85;
	vec3 c = mix(piso, persona, cubre * (1.0 - lejos));
	c = mix(c, mix(punto, medio, smoothstep(2.0, 6.0, px)), hay * lejos * 0.94);
	c *= mix(1.0, 0.62, sombra * smoothstep(0.0, 14.0, UV2.x));
	float destello = fotos * hay * step(0.9975 - 0.008 * euforia, azar(celda + floor(TIME * 9.0 + a * 9.0) * 1.31));
	ALBEDO = c * luz + vec3(2.2, 2.3, 2.6) * destello * mix(smoothstep(0.5, 0.0, length(u - vec2(0.5, 0.6))), 0.55, lejos);
}
