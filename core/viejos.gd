class_name Viejos
## Los clubes de las partidas guardadas con la versión 1: sirven para traer esas partidas a la lista nueva.

const CLUBES := [
	# Primera
	["Boca Juniors", "BOC", "10357f", "f6c700", 5, {short = "10357f"}], ["River Plate", "RIV", "ffffff", "d81e2c", 2, {short = "17181c", medias = "ffffff", tinta = "17181c"}],
	["Racing Club", "RAC", "74b9e6", "ffffff", 1, {short = "17223f", tinta = "17181c"}], ["Independiente", "IND", "d4141f", "ffffff", 0, {short = "d4141f"}],
	["San Lorenzo", "SLO", "1c2d6b", "c8202f", 1, {short = "ffffff", tinta = "ffffff"}], ["Vélez Sarsfield", "VEL", "ffffff", "1f4fa8", 6, {medias = "ffffff"}],
	["Estudiantes", "EST", "d81f2a", "ffffff", 1, {short = "17181c", medias = "ffffff", tinta = "17181c"}], ["Rosario Central", "CEN", "143c8c", "f7c81e", 1, {short = "143c8c", tinta = "ffffff"}],
	# Nacional
	["Huracán", "HUR", "ffffff", "d22630", 0, {medias = "ffffff"}], ["Talleres", "TAL", "1b2f6e", "ffffff", 1, {short = "1b2f6e", tinta = "d22630"}],
	["Argentinos Juniors", "ARG", "d8232a", "ffffff", 2, {short = "ffffff"}], ["Lanús", "LAN", "7a1a33", "ffffff", 0, {short = "7a1a33"}],
	["Newell's Old Boys", "NOB", "c9202c", "17181c", 3, {short = "17181c", tinta = "ffffff"}], ["Belgrano", "BEL", "6db6e3", "17181c", 0, {tinta = "17181c"}],
	["Platense", "PLA", "ffffff", "5a3a22", 5, {medias = "5a3a22"}], ["Tigre", "TIG", "1d3f94", "d4202c", 5, {short = "1d3f94", tinta = "ffffff"}],
	# Federal
	["Gimnasia La Plata", "GLP", "ffffff", "1b2a5e", 5, {medias = "ffffff"}], ["Unión", "UNI", "d5202b", "ffffff", 1, {short = "17223f", tinta = "17181c"}],
	["Colón", "COL", "c81f2b", "17181c", 3, {short = "17181c", tinta = "ffffff"}], ["Banfield", "BAN", "14834a", "ffffff", 1, {tinta = "17181c"}],
	["Godoy Cruz", "GOD", "1f3f98", "ffffff", 7, {short = "1f3f98"}], ["Atlético Tucumán", "ATU", "6fb7e4", "ffffff", 1, {short = "17181c", tinta = "17181c"}],
	["Defensa y Justicia", "DYJ", "f5d21c", "157a43", 0, {medias = "157a43", tinta = "157a43"}], ["Instituto", "INS", "d3212c", "ffffff", 1, {tinta = "17181c"}],
	# Metropolitana
	["Quilmes", "QUI", "ffffff", "1c3f94", 0, {medias = "ffffff"}], ["Chacarita Juniors", "CHA", "c81f2b", "17181c", 1, {short = "17181c", tinta = "ffffff"}],
	["Ferro Carril Oeste", "FER", "0f7a44", "ffffff", 0, {}], ["Atlanta", "ATL", "1b3f8f", "f5cb1f", 1, {tinta = "ffffff"}],
	["All Boys", "ALL", "ffffff", "17181c", 0, {medias = "ffffff"}], ["Nueva Chicago", "CHI", "12723f", "17181c", 1, {short = "17181c", tinta = "ffffff"}],
	["Deportivo Morón", "MOR", "ffffff", "d3202b", 7, {medias = "ffffff", tinta = "17181c"}], ["Almagro", "ALG", "1d4ea0", "17181c", 1, {short = "17181c", tinta = "ffffff"}],
	# Del exterior
	["Peñarol", "PEÑ", "17181c", "f5cc1a", 1, {short = "17181c", tinta = "ffffff"}], ["Nacional", "NAC", "ffffff", "1d3f94", 0, {medias = "ffffff"}],
	["Colo-Colo", "CCO", "ffffff", "17181c", 0, {}], ["Olimpia", "OLI", "ffffff", "17181c", 5, {medias = "ffffff"}],
	["Atlético Nacional", "ANA", "12854a", "ffffff", 1, {tinta = "17181c"}], ["Palmeiras", "PAL", "14663d", "ffffff", 0, {}],
	["Flamengo", "FLA", "c4161f", "17181c", 4, {short = "ffffff", tinta = "ffffff"}],
]

const INVENTADOS := [
	["Atlético Cumbre", "CUM", "1f4fd8", "ffffff", 1], ["Real Quebracho", "QUE", "8e1b2c", "f2d9a0", 0],
	["Puerto Bravo", "PBR", "0b6e8a", "ffd23f", 2], ["Deportivo Faro", "FAR", "f7f7f7", "d62828", 4],
	["Unión del Valle", "UDV", "1b7f3b", "ffffff", 3], ["Estrella Austral", "EAU", "59b7e8", "14213d", 0],
	["Ferro Central Sur", "FCS", "2b2b2b", "ff8c1a", 1], ["Club Ombú", "OMB", "5b2a86", "ffffff", 2],
	["Tormenta FC", "TOR", "27324a", "e8f048", 0], ["Molino Rojo", "MRO", "d7263d", "ffffff", 3],
	["Villa Zorzal", "VZO", "c98a2b", "3a2410", 4], ["Sportivo Ceibo", "CEI", "e63956", "0f3d2e", 1],
	["Brisas del Río", "BRI", "8fd3e8", "ffffff", 2], ["Los Halcones", "HAL", "15161a", "f2f2f2", 0],
	["Cantera Norte", "CNO", "9aa3ad", "c1121f", 3], ["Nueva Aurora", "NAU", "ff7f6b", "432371", 0],
	["Barrio Candela", "CAN", "ffb703", "7a1f1f", 1], ["Defensores del Puente", "DPU", "264653", "f4a261", 2],
	["Los Teros", "TER", "e9e4d4", "3d5a80", 0], ["Talleres del Viento", "TVI", "00798c", "edf6f9", 1],
	["Social Laguna", "LAG", "3a86c8", "fdf0d5", 4], ["Juventud Andén", "JAN", "2d6a4f", "ffe66d", 3],
	["Piedra Alta", "PIA", "6c757d", "ffffff", 2], ["Almacén FC", "ALM", "bc4749", "f2e8cf", 0],
	["La Canchita", "CHI", "3f8f3a", "ffffff", 0], ["Pasaje Luna", "PLU", "2a2f5b", "f5f0c9", 2],
	["Los Yuyos", "YUY", "87a330", "2f3e12", 1], ["Esquina Brava", "ESQ", "ef6c33", "1d1d1d", 3],
	["El Galpón", "GAL", "a0522d", "f0e6d6", 4], ["Tierra Colorada", "TCO", "b33a2b", "ffffff", 1],
	["Vereda Sur", "VSU", "f2c6d2", "40304d", 0], ["Club Farolito", "FTO", "ffe14d", "1c3f94", 2],
	["Nordhamn", "NOR", "f0f4f8", "0a3d62", 1], ["Monteluna", "MLU", "7b1e3a", "d4af37", 0],
	["Kasai Torae", "KAS", "ff5a36", "12130f", 4], ["Port Elwick", "ELW", "7a1fa2", "9be7ff", 3],
	["Santa Aurelia", "SAU", "ffd60a", "0b7a4b", 0], ["Zelenka", "ZEL", "0f9d58", "101820", 1],
	["Duna Dorada", "DDO", "e6c15a", "5a3a12", 2],
]
