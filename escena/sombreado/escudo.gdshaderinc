// El escudo de un club (core/escudos.gd). Lo usan la interfaz (escudo.gdshader) y el pecho de la camiseta (cuerpo.gdshader).
// q: centro en 0, x de -1 a 1 y y de -1.12 a 1.12, hacia abajo.
uniform vec3 esc_c1 : source_color;
uniform vec3 esc_c2 : source_color;
uniform vec3 esc_borde : source_color;
uniform vec3 esc_cinta : source_color;
uniform vec3 esc_figura : source_color;
uniform int esc_dibujo;
uniform int esc_marco;
uniform int esc_diseno;
uniform int esc_simbolo;
uniform bool esc_hay_foto;
uniform sampler2D esc_atlas : filter_linear_mipmap, repeat_disable;
uniform sampler2D esc_foto : source_color, filter_linear_mipmap, repeat_disable, hint_default_transparent;

uniform vec3 esc_oscuro : source_color = vec3(0.063, 0.102, 0.235);

// Negativo adentro. No es una distancia exacta: esc_lejos la corrige con la pendiente.
float esc_forma(vec2 p) {
	float x = abs(p.x);
	float y = p.y;
	if (esc_marco == 0) return y < 0.1 ? max(x / 0.92 - 1.0, -y - 1.03) : length(vec2(x / 0.92, (y - 0.1) / 0.98)) - 1.0;
	if (esc_marco == 1) {
		float arriba = -y - 0.93 - 0.14 * pow(abs(cos(x * 3.0)), 3.0);
		float lado = x - 0.9 + 0.05 * sin(clamp((y + 0.9) * 2.2, 0.0, 3.14159));
		return max(max(arriba, lado), x - 0.9 * (1.0 - pow(clamp((y - 0.15) / 0.95, 0.0, 1.2), 2.0)));
	}
	if (esc_marco == 2) return length(p) - 1.0;
	if (esc_marco == 3) return length(p / vec2(0.86, 1.09)) - 1.0;
	if (esc_marco == 4) {
		vec2 b = abs(p + vec2(0.0, 0.1)) - vec2(0.68, 0.7);
		return min(length(max(b, 0.0)) + min(max(b.x, b.y), 0.0) - 0.22, max(x * 0.9 + y - 1.09, 0.6 - y));
	}
	if (esc_marco == 5) return max(-y - 0.98 + 0.12 * x * x, x - 0.96 * (1.0 - pow(clamp((y + 0.45) / 1.55, 0.0, 1.2), 1.9)));
	if (esc_marco == 6) return max(x - 0.92, x * 0.5 + abs(y) * 0.9 - 0.97);
	return max(max(x - 0.9, -y - 1.06 + 0.3 * x * x), y > 0.0 ? length(vec2(x + 0.35, y * 1.15)) - 1.25 : -1.0);
}

float esc_lejos(vec2 p) {
	float f = esc_forma(p);
	vec2 g = vec2(esc_forma(p + vec2(0.01, 0.0)) - esc_forma(p - vec2(0.01, 0.0)), esc_forma(p + vec2(0.0, 0.01)) - esc_forma(p - vec2(0.0, 0.01))) / 0.02;
	return f / max(length(g), 0.45);
}

// Cuánto se ve lo que está donde d < 0, suavizado al tamaño de un píxel.
float esc_filo(float d, float px) { return clamp(0.5 - d / px, 0.0, 1.0); }
float esc_faja(float d, float medio, float px) { return esc_filo(abs(d) - medio, px); }

float esc_tela(vec2 q, float px) {
	switch (esc_dibujo) {
		case 1: return esc_faja(mod(q.x + 0.52, 0.52) - 0.26, 0.13, px);
		case 2: return esc_faja((q.x - q.y) * 0.7071, 0.25, px);
		case 3: return esc_filo(-q.x, px);
		case 4: return esc_faja(mod(q.y + 2.05, 0.56) - 0.28, 0.14, px);
		case 5: return esc_faja(q.y - 0.05, 0.34, px);
		case 6: return esc_faja((q.y - 0.25 + abs(q.x) * 1.1) * 0.67, 0.17, px);
		case 7: return esc_faja(q.x, 0.34, px);
		case 8: return esc_faja(mod(q.x + 1.12, 0.32) - 0.16, 0.035, px);
		case 9: return esc_filo(0.55 - abs(q.x), px);
		case 10: return mix(esc_filo(-q.x, px), esc_filo(q.x, px), esc_filo(-q.y, px));
		case 11: return esc_filo(q.y + 0.35, px);
		case 12: return esc_filo((-q.x - q.y) * 0.7071, px);
	}
	return 0.0;
}

// Distancia al borde del símbolo, en unidades de q. `radio`: medio lado.
float esc_emblema(vec2 q, float radio) {
	vec2 u = q / (radio * 2.0) + 0.5;
	if (u.x < 0.004 || u.y < 0.004 || u.x > 0.996 || u.y > 0.996) return 1.0;
	vec2 celda = vec2(float(esc_simbolo % 12), float(esc_simbolo / 12));
	vec2 hojas = vec2(textureSize(esc_atlas, 0)) / 128.0;
	return (0.5 - textureLod(esc_atlas, (celda + u) / hojas, 0.0).r) * 80.0 / 512.0 * radio * 2.0;
}

vec4 escudo(vec2 q, float px) {
	if (esc_hay_foto) {
		vec2 u = q / 2.24 + 0.5;
		return u.x < 0.0 || u.y < 0.0 || u.x > 1.0 || u.y > 1.0 ? vec4(0.0) : textureLod(esc_foto, u, clamp(log2(px / 2.24 * 192.0), 0.0, 5.0));
	}
	float d = esc_lejos(q);
	float hay = esc_filo(d, px);
	if (hay <= 0.0) return vec4(0.0);
	vec3 c = mix(esc_c1, esc_c2, esc_tela(q, px));
	vec2 centro = vec2(0.0, esc_marco == 1 || esc_marco == 5 || esc_marco == 7 ? -0.06 : 0.0);
	float radio = 0.62;
	if (esc_diseno == 0) {
		float alto = esc_marco == 6 ? -0.42 : -0.46;
		c = mix(c, esc_cinta, esc_filo(q.y - alto, px));
		c = mix(c, esc_borde, esc_faja(q.y - alto, 0.03, px));
		centro.y = 0.2;
		radio = 0.42;
	} else if (esc_diseno == 1) {
		c = mix(esc_cinta, esc_c1, esc_filo(d + 0.42, px));
		c = mix(c, esc_borde, esc_faja(d + 0.42, 0.025, px));
		radio = 0.44;
	} else if (esc_diseno == 3) {
		centro.y = -0.3;
		radio = 0.5;
	}
	float e = esc_emblema(q - centro, radio);
	if (esc_diseno == 1) {
	} else if (esc_dibujo != 0 && esc_diseno != 2) {
		// Sobre rayas el símbolo va en un disco liso para que se lea.
		float disco = length(q - centro) - radio * 1.08;
		c = mix(c, esc_borde, esc_filo(disco - 0.04, px));
		c = mix(c, esc_c1, esc_filo(disco, px));
	} else if (esc_dibujo != 0) {
		c = mix(c, esc_c1, esc_filo(e - 0.075, px));
	}
	c = mix(c, esc_figura, esc_filo(e, px));
	if (esc_diseno == 3) {
		// La cinta con las siglas, apenas arqueada.
		float y = q.y - 0.43 + 0.1 * q.x * q.x;
		c = mix(c, esc_oscuro, esc_faja(y, 0.265, px));
		c = mix(c, esc_cinta, esc_faja(y, 0.225, px));
	}
	c *= 1.0 + 0.07 * (0.5 - smoothstep(-0.05, 0.05, q.x)) + 0.05 * (-q.y); // apenas facetado, como un relieve
	c = mix(c, esc_borde, esc_filo(-d - 0.13, px));
	c = mix(c, esc_oscuro, esc_filo(-d - 0.05, px));
	return vec4(c, hay);
}
