shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
// La cara se pinta con fórmulas sobre el punto en reposo de la cabeza.
uniform vec3 piel : source_color;
uniform vec3 pelo : source_color;
uniform vec3 iris : source_color = vec3(0.25, 0.14, 0.07);
uniform float cejas = 1.0;
uniform int barba; // 0 nada, 1 de dos días, 2 bigote, 3 candado, 4 tupida
uniform float rapado = 1.0; // cuánto se ve el pelo sobre el cuero cabelludo
uniform float largo; // corrimiento de la boca de cada cara
uniform float azar;
uniform float sonrisa; // -1 triste .. 1 feliz
uniform float boca; // abierta
uniform float enojo;
uniform vec2 mirada;
varying float ojos;

float filo(float x) { return clamp(0.5 - x / max(fwidth(x), 1e-5), 0.0, 1.0); }
float blando(float a, float b, float x) { return smoothstep(a, b, x); }
float hash(vec3 p) { return fract(sin(dot(p, vec3(41.7, 289.3, 113.1))) * 43758.5); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 q = b - a; float h = clamp(dot(p - a, q) / dot(q, q), 0.0, 1.0); return length(p - a - q * h); }
float ruido(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z); }

void vertex() {
	float t = fract(TIME * 0.27 + azar * 7.0);
	ojos = 1.0 - smoothstep(0.0, 0.012, t) * (1.0 - smoothstep(0.02, 0.036, t)); // pestañeo
}

void fragment() {
	vec3 p = vec3(UV, -UV2.x); // z hacia adelante
	float x = abs(p.x), frente = step(0.03, p.z);
	float oscura = 1.0 - dot(piel, vec3(0.3, 0.5, 0.2));
	vec3 rubor = piel * vec3(0.94, 0.66, 0.6);
	vec3 c = piel;
	ROUGHNESS = 0.58; SPECULAR = 0.38;
	// Mejillas, nariz y orejas con más sangre.
	c = mix(c, rubor, 0.42 * blando(0.03, 0.0, length(vec2(x - 0.043, p.y - 0.128))) * frente);
	c = mix(c, rubor, 0.38 * blando(0.02, 0.0, length(p - vec3(0.0, 0.12, 0.108))));
	c = mix(c, rubor, 0.45 * smoothstep(0.077, 0.081, x) * step(p.z, 0.03));
	c = mix(c, piel * vec3(0.82, 0.7, 0.7), 0.4 * blando(0.024, 0.008, length(vec2(x - 0.0325, (p.y - 0.153) * 1.4))) * frente);
	c *= 0.97 + 0.06 * ruido(p * 260.0);

	// Boca.
	float my = p.y - (0.0885 - largo * 0.6);
	float curva = sonrisa * (x * x * 13.0 - 0.0018);
	float cierre = my - curva;
	float ancho = 0.0215 + 0.004 * max(sonrisa, 0.0);
	vec3 labio = mix(piel * vec3(0.86, 0.52, 0.5), piel * vec3(0.78, 0.6, 0.6), oscura);
	float sup = (0.0066 - 0.0022 * blando(0.005, 0.0, x)) * (1.0 - pow(x / ancho, 2.0));
	float inf = 0.0085 * (1.0 - pow(x / ancho, 2.0));
	float enlabio = (cierre > 0.0 ? filo(cierre - sup) : filo(-cierre - inf)) * step(x, ancho) * step(0.06, p.z);
	c = mix(c, labio, enlabio * 0.72);
	c = mix(c, vec3(0.16, 0.05, 0.05), blando(0.0014, 0.0004, abs(cierre)) * step(x, ancho) * frente * 0.75);
	if (boca > 0.01) {
		float ab = 0.0145 * boca * sqrt(max(0.0, 1.0 - pow(x / (ancho * 0.95), 2.0)));
		float dentro = filo(abs(cierre + 0.002) - ab) * step(0.06, p.z) * step(x, ancho * 0.93);
		vec3 hueco = vec3(0.14, 0.03, 0.035);
		hueco = mix(hueco, vec3(0.62, 0.24, 0.24), blando(-0.004, -0.012, cierre) * boca);
		hueco = mix(hueco, vec3(0.93, 0.91, 0.86), filo(ab - 0.0062 - cierre - 0.002) * step(0.0, ab - 0.003));
		c = mix(c, hueco, dentro);
	}

	// Ojos: blanco, iris, pupila, brillo y párpado.
	vec3 eo = vec3(x, p.y, p.z) - vec3(0.0322, 0.1555, 0.0705);
	float en = filo(length(eo) - 0.0169) * step(0.004, eo.z);
	vec2 m = vec2(p.x < 0.0 ? -1.0 : 1.0, 1.0) * vec2(eo.x, eo.y) - mirada * 0.0045;
	m.x += (p.x < 0.0 ? -1.0 : 1.0) * 0.0006;
	float r = length(m - vec2(0.0, -0.0006));
	vec3 globo = vec3(0.93, 0.92, 0.9) * (0.82 + 0.18 * blando(0.006, -0.004, eo.y));
	globo = mix(globo, mix(iris * 0.55, iris * 1.5, blando(0.0068, 0.002, r)), filo(r - 0.0069));
	globo = mix(globo, vec3(0.02), filo(r - 0.0031));
	globo = mix(globo, vec3(1.0), filo(length(m - vec2(0.0022, 0.0022)) - 0.0012));
	float alto = 0.0071 * ojos * (1.0 - 0.28 * enojo - 0.22 * max(sonrisa, 0.0) + 0.25 * boca);
	float tapa = eo.y - alto * (1.0 - pow(eo.x / 0.0165, 2.0));
	float baja = -eo.y - 0.0068 * (1.0 - 0.35 * max(sonrisa, 0.0)) * (1.0 - pow(eo.x / 0.0165, 2.0));
	float ver = filo(max(tapa, baja)) * en;
	c = mix(c, globo, ver);
	if (ver > 0.5) { ROUGHNESS = 0.12; SPECULAR = 0.6; }
	c = mix(c, vec3(0.06, 0.035, 0.03), en * blando(0.0019, 0.0006, abs(tapa)) * 0.92);
	c = mix(c, piel * vec3(0.6, 0.42, 0.4), en * blando(0.0012, 0.0003, abs(baja)) * 0.5);

	// Cejas.
	vec2 q = vec2(x, p.y);
	float ceja = min(seg(q, vec2(0.0125, 0.1735 - 0.006 * enojo + 0.0045 * boca), vec2(0.0335, 0.1795 + 0.0045 * boca)),
		seg(q, vec2(0.0335, 0.1795 + 0.0045 * boca), vec2(0.0505, 0.1738 + 0.002 * enojo + 0.003 * boca)) + 0.0009);
	float pelito = 0.75 + 0.5 * ruido(vec3(p.x * 900.0, p.y * 300.0, 1.0));
	c = mix(c, pelo * 0.62, blando(0.0042 * cejas, 0.0024 * cejas, ceja) * frente * clamp(pelito, 0.0, 1.0) * 0.95);

	// Pelo al ras y barba.
	float a = atan(x, p.z + 0.01);
	float linea = 0.222;
	linea = mix(linea, 0.21, blando(0.5, 0.85, a)); linea = mix(linea, 0.176, blando(0.85, 1.12, a));
	linea = mix(linea, 0.142, blando(1.12, 1.45, a)); linea = mix(linea, 0.17, blando(1.45, 1.75, a));
	linea = mix(linea, 0.12, blando(1.75, 2.1, a)); linea = mix(linea, 0.085, blando(2.1, 3.1, a));
	float cuero = blando(-0.004, 0.005, p.y - linea) * (1.0 - step(0.0765, x) * step(p.y, 0.182));
	c = mix(c, mix(piel, pelo, 0.86) * (0.8 + 0.4 * ruido(p * 700.0)), cuero * rapado);
	if (barba > 0) {
		float tope = 0.108 + 0.05 * blando(0.045, 0.075, x) - 0.02 * blando(0.02, 0.0, x);
		float zona = blando(0.008, -0.006, p.y - tope) * blando(0.026, 0.045, p.y) * blando(-0.012, 0.004, p.z);
		float bigote = blando(0.0068, 0.004, abs(my - 0.0135 + x * 0.27)) * blando(0.032, 0.027, x) * frente;
		float candado = max(bigote, blando(0.026, 0.021, length(vec2(x, (my + 0.018) * 0.95))) * step(my, 0.012) * frente);
		float d = barba == 1 ? max(zona, bigote) * 0.42 : (barba == 2 ? bigote * 0.92 : (barba == 3 ? candado * 0.85 : max(zona, bigote) * 0.9));
		d *= 1.0 - enlabio;
		if (boca > 0.01) d *= 1.0 - filo(abs(cierre + 0.002) - 0.0145 * boca) * step(x, ancho);
		c = mix(c, mix(piel, pelo, 0.9) * (0.75 + 0.5 * ruido(p * 800.0)), d);
	}
	float borde = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = c * mix(vec3(0.45, 0.36, 0.36), vec3(1.0), ver > 0.5 ? 1.0 : COLOR.r) + borde * 0.045;
}
