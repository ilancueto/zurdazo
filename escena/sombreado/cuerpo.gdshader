shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
// Piel, camiseta, short, medias y botines de una misma malla.
// UV.xy + UV2.x: punto en reposo. UV2.y: qué parte es. COLOR.r: sombra de contacto.
uniform vec3 piel : source_color;
uniform vec3 c1 : source_color;
uniform vec3 c2 : source_color;
uniform vec3 c3 : source_color;
uniform vec3 pantalon : source_color;
uniform vec3 medias : source_color;
uniform vec3 bot1 : source_color;
uniform vec3 bot2 : source_color;
uniform vec3 guantes : source_color;
uniform vec3 tinta : source_color;
uniform int dibujo;
uniform int numero;
uniform bool larga;
uniform sampler2D digitos : filter_linear_mipmap, repeat_disable;
varying float parte;

float filo(float x) { return clamp(0.5 - x / max(fwidth(x), 1e-5), 0.0, 1.0); } // 1 donde x < 0
float banda(float x, float m) { return filo(abs(x) - m); }

float digito(int d, vec2 q) {
	if (q.x < 0.02 || q.x > 0.98 || q.y < 0.0 || q.y > 1.0) return 0.0;
	return texture(digitos, vec2((float(d) + q.x) / 10.0, q.y)).r;
}
float cifra(vec2 q) { // q: 0..1 en el alto, centrado en x
	if (numero > 9) {
		return max(digito(numero / 10, vec2(q.x / 0.62 + 1.0, q.y)), digito(numero % 10, vec2(q.x / 0.62, q.y)));
	}
	return digito(numero, vec2(q.x / 0.66 + 0.5, q.y));
}

vec3 tela(vec2 q, float z, bool manga) {
	float k = 0.0, t = 0.0;
	if (dibujo == 1) k = banda(abs(fract(q.x / 0.112) - 0.5) * 0.112, 0.028);          // bastones
	else if (dibujo == 2) k = manga ? 0.0 : banda((q.x * (z < 0.0 ? 1.0 : -1.0)) * 0.74 + (q.y - 1.18) * 0.67, 0.047); // banda cruzada
	else if (dibujo == 3) k = filo(-q.x);                                                  // mitades
	else if (dibujo == 4) k = manga ? banda(abs(fract(q.x / 0.13) - 0.5) * 0.13, 0.0325) : banda(abs(fract((q.y - 0.02) / 0.13) - 0.5) * 0.13, 0.0325); // aros
	else if (dibujo == 5) k = manga ? 0.0 : banda(q.y - 1.225, 0.068);                   // franja al medio
	else if (dibujo == 6) k = manga ? 0.0 : banda(q.y - 1.13 - abs(q.x) * 1.05, 0.042);  // V
	else if (dibujo == 7) k = manga ? 0.0 : banda(q.x, 0.062);                             // franja vertical
	else if (dibujo == 8) k = banda(abs(fract(q.x / 0.05) - 0.5) * 0.05, 0.0022);        // rayitas
	else if (dibujo == 9) k = manga ? 1.0 : 0.0;                                            // mangas
	else if (dibujo == 10) k = filo(-q.x * (q.y - 1.2));                                   // cuartos
	else if (dibujo == 11) k = manga ? 0.0 : filo(1.33 - q.y);                              // canesú
	if (dibujo == 5) t = manga ? 0.0 : max(banda(q.y - 1.302, 0.009), banda(q.y - 1.148, 0.009));
	vec3 c = mix(c1, c2, k);
	return mix(c, c3, t);
}

void vertex() { parte = UV2.y; }

void fragment() {
	vec3 p = vec3(UV, UV2.x);
	float ao = COLOR.r;
	vec3 c = piel;
	ROUGHNESS = 0.62;
	SPECULAR = 0.35;
	if (parte > 4.5) {
		c = mix(guantes, c1, banda(fract(p.y * 26.0) - 0.5, 0.16) * 0.55);
		ROUGHNESS = 0.8;
	} else if (parte > 3.5) {
		// Botín: suela, capellada, lengüeta y cordones.
		float suela = filo(p.y + 0.058);
		c = mix(bot1, bot2, suela);
		c = mix(c, bot2, banda(p.z + 0.035 + p.y * 0.9, 0.0085) * step(0.018, abs(p.x)) * (1.0 - suela));
		c = mix(c, bot2, banda(p.z + 0.012 + p.y * 0.9, 0.0085) * step(0.018, abs(p.x)) * (1.0 - suela));
		float cordon = banda(abs(p.x), 0.015) * step(p.z, -0.035) * step(-0.105, p.z) * step(-0.045, p.y);
		c = mix(c, bot2, cordon * step(0.5, fract(p.z * 62.0)));
		ROUGHNESS = 0.34;
		SPECULAR = 0.5;
	} else if (parte > 2.5) {
		c = medias;
		c = mix(c, c == c2 ? c1 : c2, banda(p.y - 0.338, 0.006) + banda(p.y - 0.318, 0.004));
		c *= 0.94 + 0.06 * step(0.5, fract(p.x * 160.0));
		ROUGHNESS = 0.95;
	} else if (parte > 1.75) {
		c = pantalon;
		c = mix(c, c1 == pantalon ? c2 : c1, banda(p.y + 0.298, 0.006));
		ROUGHNESS = 0.8;
	} else if (parte > 0.75) {
		// La manga empieza en una costura limpia y ahí el dibujo sigue el largo del brazo.
		vec2 h = vec2(abs(p.x) - 0.185, p.y - 1.44);
		vec2 m = vec2(0.7961 * h.x + 0.6052 * h.y, -0.6052 * h.x + 0.7961 * h.y); // colgada hacia -y
		float costura = 0.166 - max(0.0, 1.44 - p.y) * 0.02 - abs(p.x);
		bool manga = parte > 1.25 || (costura < 0.0 && m.x > -0.12);
		c = tela(manga ? vec2(0.2 - m.y, m.y) : p.xy, p.z, manga);
		if (manga) c = mix(c, c3, banda(m.y + (larga ? 0.522 : 0.246), 0.012));
		else c = mix(c, c3, filo(1.498 + 0.34 * p.z - p.y) * filo(abs(p.x) - 0.09));
		c *= 1.0 - 0.16 * banda(costura, 0.0016) * step(-0.12, m.x) * step(parte, 1.25);
		if (!manga && numero > 0) {
			float n = 0.0;
			if (p.z > 0.03) n = cifra(vec2(p.x, 1.395 - p.y) / 0.25);
			else if (p.z < -0.03) n = cifra(vec2(-p.x - 0.066, 1.345 - p.y) / 0.068);
			c = mix(c, tinta, smoothstep(0.35, 0.65, n));
		}
		// Tejido.
		c *= 0.97 + 0.03 * sin(p.x * 900.0) * sin(p.y * 900.0);
		ROUGHNESS = 0.78;
	} else {
		// Codos y rodillas apenas más oscuros y rojizos.
		float junta = smoothstep(0.09, 0.0, abs(p.y - 0.5)) * 0.35;
		c = mix(c, c * vec3(0.9, 0.72, 0.66), junta);
	}
	float borde = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = c * mix(vec3(0.42, 0.36, 0.4), vec3(1.0), ao) + borde * 0.05;
}
