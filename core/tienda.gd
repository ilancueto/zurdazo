class_name Tienda
## Catálogo. Nada tiene precio: "Conseguir" lo agrega al armario.

const RUBROS := {
	botines = "Botines", pelotas = "Pelotas", festejos = "Festejos", mejoras = "Mejoras",
}

const COSAS := {
	# Botines: color, detalle y ayuda en un atributo.
	b_clasico = {rubro = "botines", nombre = "Clásico", texto = "Negro de toda la vida", c1 = "1b1b1f", c2 = "ffffff"},
	b_rayo = {rubro = "botines", nombre = "Rayo", texto = "+6 potencia", c1 = "e8f048", c2 = "15161a", da = {potencia = 6}},
	b_aguja = {rubro = "botines", nombre = "Aguja", texto = "+6 precisión", c1 = "ffffff", c2 = "ff4b3e", da = {precision = 6}},
	b_caracol = {rubro = "botines", nombre = "Caracol", texto = "+6 efecto", c1 = "7b3fe4", c2 = "9be7ff", da = {efecto = 6}},
	b_cartero = {rubro = "botines", nombre = "Cartero", texto = "+6 pase", c1 = "1f4fd8", c2 = "ffd23f", da = {pase = 6}},
	b_potrillo = {rubro = "botines", nombre = "Potrillo", texto = "+6 gambeta", c1 = "a0522d", c2 = "f0e6d6", da = {gambeta = 6}},
	b_oro = {rubro = "botines", nombre = "Domingo de gloria", texto = "+5 en todo", c1 = "e9b949", c2 = "fff6d8",
		da = {potencia = 5, precision = 5, efecto = 5, pase = 5, gambeta = 5}},
	# Pelotas
	p_clasica = {rubro = "pelotas", nombre = "Gajos", texto = "Blanca y negra", c1 = "f7f7f2", c2 = "17181c"},
	p_barrio = {rubro = "pelotas", nombre = "De goma", texto = "La de la vereda", c1 = "e2553d", c2 = "f3e6c8"},
	p_noche = {rubro = "pelotas", nombre = "Nocturna", texto = "Se ve de lejos", c1 = "e8f048", c2 = "1c3f94"},
	p_mar = {rubro = "pelotas", nombre = "Marea", texto = "Azul y espuma", c1 = "f0fbff", c2 = "0b6e8a"},
	p_fuego = {rubro = "pelotas", nombre = "Brasa", texto = "Naranja encendido", c1 = "2b1a14", c2 = "ff7a1a"},
	p_oro = {rubro = "pelotas", nombre = "Final", texto = "Para noches de copa", c1 = "fff6d8", c2 = "c9962b"},
	# Festejos
	f_brazos = {rubro = "festejos", nombre = "Al cielo", texto = "Brazos arriba", pose = "brazos"},
	f_avion = {rubro = "festejos", nombre = "Avioncito", texto = "A volar por el área", pose = "avion"},
	f_rodillas = {rubro = "festejos", nombre = "De rodillas", texto = "Deslizada larga", pose = "rodillas"},
	f_salto = {rubro = "festejos", nombre = "Salto y puño", texto = "Con toda la bronca", pose = "salto"},
	f_baile = {rubro = "festejos", nombre = "Cumbia", texto = "Cadera y pasito", pose = "baile"},
	f_estatua = {rubro = "festejos", nombre = "Estatua", texto = "Quieto y serio", pose = "estatua"},
	f_medialuna = {rubro = "festejos", nombre = "Medialuna", texto = "Vuelta en el aire", pose = "medialuna"},
	f_saltitos = {rubro = "festejos", nombre = "Con la tribuna", texto = "Saltando con la gente", pose = "saltitos"},
	f_senala = {rubro = "festejos", nombre = "Para vos", texto = "Señala a la platea", pose = "senala"},
	# Mejoras: se prenden y se apagan.
	m_ojo = {rubro = "mejoras", nombre = "Ojo de águila", texto = "Muestra el recorrido del tiro mientras lo dibujás"},
	m_revancha = {rubro = "mejoras", nombre = "Revancha", texto = "Una vez por partido, repetís una chance fallada"},
	m_pulmon = {rubro = "mejoras", nombre = "Pulmón extra", texto = "Una chance más por partido"},
	m_capitan = {rubro = "mejoras", nombre = "Capitán", texto = "Tus compañeros meten más goles"},
	m_muralla = {rubro = "mejoras", nombre = "Muralla", texto = "Tu arquero recibe menos goles"},
	m_maestro = {rubro = "mejoras", nombre = "Buen maestro", texto = "Ganás el doble de experiencia"},
}

const DE_ENTRADA := ["b_clasico", "p_clasica", "f_brazos"]


static func de(rubro: String) -> Array:
	return COSAS.keys().filter(func(k): return COSAS[k].rubro == rubro)
