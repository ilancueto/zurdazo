shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_disabled;
// Piel, camiseta, short, medias y botines de una misma malla.
// UV2.y: qué parte es. UV.xy + UV2.x: coordenadas de la tela o de la piel (ver personas.py). COLOR.r: sombra de contacto.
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
uniform bool con_escudo;
uniform bool con_nombre;
uniform bool traje; // de calle: pantalón largo y manos sin guantes
uniform sampler2D nombre : filter_linear_mipmap, repeat_disable;
uniform sampler2D digitos : filter_linear_mipmap, repeat_disable;
global uniform vec4 contraluz_g;
#define contraluz contraluz_g.rgb
varying float parte;
#include "res://escena/sombreado/escudo.gdshaderinc"

float filo(float x) { return clamp(0.5 - x / max(fwidth(x), 1e-5), 0.0, 1.0); } // 1 donde x < 0
float banda(float x, float m) { return filo(abs(x) - m); }

float digito(int d, vec2 q) {
	if (q.x < 0.02 || q.x > 0.98 || q.y < 0.0 || q.y > 1.0) return 0.0;
	return texture(digitos, vec2((float(d) + q.x) / 10.0, q.y)).r;
}
float cifra(vec2 q) { // q: 0..1 en el alto, centrado en x
	if (numero > 9) {
		return max(digito(numero / 10, vec2((q.x + 0.25) / 0.62 + 0.5, q.y)), digito(numero % 10, vec2((q.x - 0.25) / 0.62 + 0.5, q.y)));
	}
	return digito(numero, vec2(q.x / 0.66 + 0.5, q.y));
}

vec3 tela(vec2 q, float z, bool manga) {
	float k = 0.0, t = 0.0;
	if (dibujo == 1) k = banda(abs(fract(q.x / 0.112) - 0.5) * 0.112, 0.028);          // bastones
	else if (dibujo == 2) k = manga ? 0.0 : banda((q.x * (z > 0.0 ? 1.0 : -1.0)) * 0.74 + (q.y - 1.18) * 0.67, 0.047); // banda cruzada
	else if (dibujo == 3) k = filo(-q.x);                                                  // mitades
	else if (dibujo == 4) k = manga ? banda(abs(fract(q.x / 0.13) - 0.5) * 0.13, 0.0325) : banda(abs(fract((q.y - 0.02) / 0.13) - 0.5) * 0.13, 0.0325); // aros
	else if (dibujo == 5) k = manga ? 0.0 : banda(q.y - 1.225, 0.068);                   // franja al medio
	else if (dibujo == 6) k = manga ? 0.0 : banda(q.y - 1.13 - abs(q.x) * 1.05, 0.042);  // V
	else if (dibujo == 7) k = manga ? 0.0 : banda(q.x, 0.062);                             // franja vertical
	else if (dibujo == 8) k = banda(abs(fract(q.x / 0.05) - 0.5) * 0.05, 0.0022);        // rayitas
	else if (dibujo == 9) k = manga ? 1.0 : 0.0;                                            // mangas
	else if (dibujo == 10) k = filo(-q.x * (q.y - 1.2));                                   // cuartos
	else if (dibujo == 11) k = manga ? 0.0 : filo(1.33 - q.y);                              // canesú
	else if (dibujo == 12) k = manga ? 0.0 : filo(q.x * 0.8 + (q.y - 1.18) * 0.6); // diagonal
	if (dibujo == 5) t = manga ? 0.0 : max(banda(q.y - 1.302, 0.009), banda(q.y - 1.148, 0.009));
	vec3 c = mix(c1, c2, k);
	return mix(c, c3, t);
}

// Pliegues de la tela, en metros de relieve: caen en diagonal desde la axila y se juntan en la cintura.
float pliegue(vec3 q, float junta) {
	float s = q.x > 0.0 ? 1.0 : -1.0;
	float a = sin(q.y * 46.0 + s * q.x * 34.0 + 2.2 * sin(q.x * 13.0 + q.z * 9.0));
	float b = sin(q.y * 21.0 - s * q.x * 27.0 + q.z * 24.0 + 1.7 * sin(q.y * 11.0));
	return (a * a * a * 0.0040 + b * 0.0042) * junta;
}
void vertex() {
	parte = UV2.y;
	if (traje) {
		// El pantalón largo sale del corto: se afina hacia la rodilla y las piernas engordan hasta encontrarlo.
		if (parte > 1.75 && parte < 2.5) VERTEX -= NORMAL * 0.022 * smoothstep(0.3, 0.8, UV.y);
		else if ((parte < 0.75 && UV.y < 0.9) || (parte > 2.5 && parte < 3.5)) VERTEX += NORMAL * (0.02 + 0.012 * smoothstep(0.3, 0.55, parte < 0.75 ? UV.y : 0.3));
	}
}

void fragment() {
	vec3 p = vec3(UV, UV2.x);
	float ao = COLOR.r;
	vec3 c = piel * vec3(1.0, 0.92, 0.86);
	ROUGHNESS = 0.62;
	SPECULAR = 0.35;
	float trama = 0.0;
	if (parte > 4.5) {
		c = mix(guantes, c1, banda(fract(p.y * 26.0) - 0.5, 0.16) * 0.55);
		ROUGHNESS = 0.8;
	} else if (parte > 3.5) {
		// Botín: suela, capellada, lengüeta y cordones.
		p.z = -p.z;
		float suela = filo(p.y + 0.058);
		c = mix(bot1, bot2, suela);
		c = mix(c, bot2, banda(p.z + 0.035 + p.y * 0.9, 0.0085) * step(0.018, abs(p.x)) * (1.0 - suela));
		c = mix(c, bot2, banda(p.z + 0.012 + p.y * 0.9, 0.0085) * step(0.018, abs(p.x)) * (1.0 - suela));
		float cordon = banda(abs(p.x), 0.015) * step(p.z, -0.035) * step(-0.105, p.z) * step(-0.045, p.y);
		c = mix(c, bot2, cordon * step(0.5, fract(p.z * 62.0)));
		ROUGHNESS = 0.32;
		SPECULAR = 0.5;
	} else if (parte > 2.5) {
		c = medias;
		vec3 otro = medias == c2 ? c1 : c2;
		c = mix(c, otro, banda(p.y - 0.062, 0.012) + banda(p.y - 0.1, 0.008));
		c *= 0.93 + 0.07 * step(0.5, fract(p.x * 13.0));
		ROUGHNESS = 0.95;
	} else if (parte > 1.75) {
		if (p.y < 0.05 || (traje && p.y > 0.975)) discard; // la cintura va debajo de la camiseta y asomaba entre los pliegues
		c = pantalon;
		vec3 otro = c1 == pantalon ? c2 : c1;
		c = mix(c, otro, banda(p.y - 0.965, 0.012));
		c = mix(c, otro, banda(abs(p.x) - 1.57, 0.09) * step(0.0, p.y)
			* step(fwidth(p.x), 40.0 * length(fwidth(VERTEX)))); // en la costura el ángulo salta de +PI a -PI
		trama = 1.0;
		ROUGHNESS = 0.8;
	} else if (parte > 0.75) {
		bool manga = parte > 1.25;
		float alto = 0.875 + p.y * 0.625;
		c = tela(manga ? vec2(p.x * 0.075, -p.y * (larga ? 0.5 : 0.2)) : vec2(p.x, alto), p.z, manga);
		if (manga) c = mix(c, c3, step(0.93 + (larga ? 0.035 : 0.0), p.y));
		else {
			c = mix(c, c3, filo(1.5365 - 0.62 * (p.z - 0.0144) - (0.9253 + p.y * 0.6342)));
			c *= 1.0 - 0.2 * banda(p.y - 0.018, 0.0015);
			// Escudo en el corazón.
			if (con_escudo && p.z > 0.0) {
				vec2 q = vec2(-p.x - 0.066, 1.35 - alto) / 0.038;
				float px = max(length(fwidth(q)) * 0.75, 1e-3);
				if (max(abs(q.x), abs(q.y)) < 1.2) { vec4 e = escudo(q, px); c = mix(c, e.rgb, e.a); }
			}
			if (numero > 0) {
				float n = 0.0;
				if (p.z < -0.02 && con_nombre) {
					n = cifra(vec2(p.x, 1.362 - alto) / 0.215);
					vec2 q = vec2(p.x / 0.33 + 0.5, (1.452 - alto) / 0.0722);
					if (q.x > 0.0 && q.x < 1.0 && q.y > 0.0 && q.y < 1.0) n = max(n, texture(nombre, q).r);
				}
				else if (p.z < -0.02) n = cifra(vec2(p.x, 1.40 - alto) / 0.235);
				else if (p.z > 0.03) n = cifra(vec2(-p.x + 0.075, 1.385 - alto) / 0.07);
				c = mix(c, tinta, smoothstep(0.35, 0.65, n));
			}
		}
		trama = 1.0;
		ROUGHNESS = 0.74;
	} else {
		// Codos y rodillas apenas más oscuros y rojizos.
		float junta = max(smoothstep(0.07, 0.0, abs(p.y - 0.53)), smoothstep(0.05, 0.0, abs(p.y - 1.25)) * step(p.z, 0.0)) * 0.3;
		c = mix(c, c * vec3(0.9, 0.72, 0.66), junta);
	}
	if (traje) {
		if (parte > 4.5) c = piel * vec3(1.0, 0.92, 0.86);
		else if ((parte > 1.75 && parte < 3.5) || (parte < 0.75 && p.y < 0.9)) { c = pantalon; ROUGHNESS = 0.9; }
	}
	if (trama > 0.5) c *= 0.965 + 0.035 * sin(SCREEN_UV.x * 0.0 + p.x * 1400.0) * sin(p.y * 1400.0);
	if (trama > 0.5) {
		bool torso = parte > 0.75 && parte < 1.25;
		float junta = torso ? 0.35 + 0.9 * smoothstep(0.55, 0.0, p.y) + 0.35 * smoothstep(0.06, 0.16, abs(p.x)) : 0.9;
		vec3 q = parte > 1.75 ? vec3(p.x * 0.09, p.y * 0.4, 0.0) : (torso ? vec3(p.x, p.y * 0.625, p.z) : vec3(p.x * 0.075, p.y * 0.22, 0.0));
		float h = pliegue(q, junta);
		vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX), r1 = cross(dy, NORMAL), r2 = cross(NORMAL, dx);
		float det = dot(dx, r1);
		vec3 g = sign(det) * (clamp(dFdx(h), -0.006, 0.006) * r1 + clamp(dFdy(h), -0.006, 0.006) * r2);
		float cerca = 1.0 - smoothstep(0.004, 0.012, length(dx)); // de lejos sería ruido
		NORMAL = normalize(mix(NORMAL, normalize(abs(det) * NORMAL - g), cerca));
		c *= 1.0 + h * 30.0 * cerca;
	}
	float borde = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	float cielo = clamp(dot(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz) * 0.6 + 0.4, 0.0, 1.0);
	EMISSION = (c * 0.55 + 0.05) * contraluz * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6) * cielo * smoothstep(0.2, 0.9, ao);
	if (!FRONT_FACING) c *= 0.45; // el revés de la tela
	ALBEDO = c * mix(vec3(0.34, 0.29, 0.33), vec3(1.0), smoothstep(0.05, 0.95, ao)) + borde * 0.04;
}
