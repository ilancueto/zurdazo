class_name Equipos
## Catálogo de ligas, clubes y selecciones. Nombres de clubes, estadios y ciudades: datos públicos (openfootball y conocimiento general).
## Los planteles son inventados y los escudos son dibujos propios.
## Una línea por equipo:  nombre;sigla;camiseta;estadio;ciudad;capacidad en miles;forma del estadio
## Camiseta: color 1, color 2, dibujo (los de cuerpo.gdshader), short, medias y número. "-" deja el de siempre.
## El orden dentro de cada liga es, a ojo, de más fuerte a más débil. OJO: el número de cada equipo es su posición; los nuevos van al final de todo.

const TINTAS := {
	W = "ffffff", K = "17181c", R = "d4202c", N = "17223f", A = "1b3f98", C = "74b9e6", G = "12803f", Y = "f5cc1a", O = "f37021", V = "5b2a86",
	B = "7a1a33", M = "5a3a22", H = "8a93a3", D = "0d5c36", P = "f2a7c0", E = "2f6fd0", L = "8dc63f", T = "0a8f9c", X = "c9a24a",
}

## Cada liga: país, nombre, nivel (0 es la más alta de ese país), confederación, fuerzas (la más baja y la más alta).
const LIGAS := [
	{id = "arg1", pais = "Argentina", nombre = "Primera", nivel = 0, zona = "sur", fuerza = [58, 82]},
	{id = "arg2", pais = "Argentina", nombre = "Nacional", nivel = 1, zona = "sur", fuerza = [42, 59]},
	{id = "arg3", pais = "Argentina", nombre = "Ascenso", nivel = 2, zona = "sur", fuerza = [28, 43]},
	{id = "bra", pais = "Brasil", nombre = "Liga de Brasil", nivel = 0, zona = "sur", fuerza = [66, 88]},
	{id = "uru", pais = "Uruguay", nombre = "Liga de Uruguay", nivel = 0, zona = "sur", fuerza = [46, 74]},
	{id = "chi", pais = "Chile", nombre = "Liga de Chile", nivel = 0, zona = "sur", fuerza = [47, 72]},
	{id = "col", pais = "Colombia", nombre = "Liga de Colombia", nivel = 0, zona = "sur", fuerza = [50, 75]},
	{id = "par", pais = "Paraguay", nombre = "Liga de Paraguay", nivel = 0, zona = "sur", fuerza = [47, 72]},
	{id = "per", pais = "Perú", nombre = "Liga de Perú", nivel = 0, zona = "sur", fuerza = [44, 69]},
	{id = "ecu", pais = "Ecuador", nombre = "Liga de Ecuador", nivel = 0, zona = "sur", fuerza = [47, 73]},
	{id = "mex", pais = "México", nombre = "Liga de México", nivel = 0, zona = "norte", fuerza = [58, 80]},
	{id = "esp", pais = "España", nombre = "Liga de España", nivel = 0, zona = "europa", fuerza = [70, 97]},
	{id = "ing", pais = "Inglaterra", nombre = "Liga de Inglaterra", nivel = 0, zona = "europa", fuerza = [74, 97]},
	{id = "ita", pais = "Italia", nombre = "Liga de Italia", nivel = 0, zona = "europa", fuerza = [68, 93]},
	{id = "ale", pais = "Alemania", nombre = "Liga de Alemania", nivel = 0, zona = "europa", fuerza = [67, 95]},
	{id = "fra", pais = "Francia", nombre = "Liga de Francia", nivel = 0, zona = "europa", fuerza = [65, 96]},
	{id = "por", pais = "Portugal", nombre = "Liga de Portugal", nivel = 0, zona = "europa", fuerza = [56, 88]},
	{id = "hol", pais = "Países Bajos", nombre = "Liga de Países Bajos", nivel = 0, zona = "europa", fuerza = [57, 87]},
	{id = "sel", pais = "", nombre = "Selecciones", nivel = 0, zona = "mundo", fuerza = [58, 97]},
]

const TEXTO := {
arg1 = """River Plate;RIV;W R 2 K W K;Monumental;Buenos Aires;85;ovalo
Boca Juniors;BOC;10357f f6c700 5 10357f - W;La Bombonera;Buenos Aires;57;caja
Racing Club;RAC;C W 1 N - K;El Cilindro;Avellaneda;55;cilindro
Vélez Sarsfield;VEL;W A 6 - W -;José Amalfitani;Buenos Aires;49;ovalo
Estudiantes;EST;R W 1 K W K;Jorge Luis Hirschi;La Plata;32;tribunas
Rosario Central;CEN;143c8c f7c81e 1 143c8c - W;Gigante de Arroyito;Rosario;46;ovalo
Independiente;IND;R W 0 R - -;Libertadores de América;Avellaneda;42;ovalo
Talleres;TAL;N W 1 N - R;Mario Alberto Kempes;Córdoba;57;ovalo
Argentinos Juniors;ARG;R W 2 W - -;Diego Armando Maradona;Buenos Aires;26;tribunas
Lanús;LAN;B W 0 B - -;La Fortaleza;Lanús;47;herradura
San Lorenzo;SLO;1c2d6b c8202f 1 W - W;Pedro Bidegain;Buenos Aires;48;herradura
Huracán;HUR;W R 0 - W -;El Palacio;Buenos Aires;48;ovalo
Defensa y Justicia;DYJ;Y G 0 - G G;Norberto Tomaghello;Florencio Varela;20;tribunas
Newell's Old Boys;NOB;R K 3 K - W;Marcelo Bielsa;Rosario;42;ovalo
Belgrano;BEL;C K 0 - - K;Julio César Villagra;Córdoba;38;tribunas
Independiente Rivadavia;IRI;A W 0 - - -;Bautista Gargantini;Mendoza;24;tribunas
Tigre;TIG;A R 5 A - W;José Dellagiovanna;Victoria;26;tribunas
Platense;PLA;W M 5 - M -;Ciudad de Vicente López;Florida;28;tribunas
Unión;UNI;R W 1 N - K;15 de Abril;Santa Fe;27;tribunas
Gimnasia La Plata;GLP;W N 5 - W -;El Bosque;La Plata;24;tribunas
Banfield;BAN;G W 1 - - K;Florencio Sola;Banfield;34;tribunas
Instituto;INS;R W 1 - - K;Juan Domingo Perón;Córdoba;26;tribunas
Atlético Tucumán;ATU;C W 1 K - K;Monumental José Fierro;Tucumán;35;tribunas
Central Córdoba;CCS;K W 1 - - R;Alfredo Terrera;Santiago del Estero;16;tribunas
Barracas Central;BAR;R W 1 - - K;Claudio Tapia;Buenos Aires;5;tribunas
Deportivo Riestra;RIE;K W 0 - - -;Guillermo Laza;Buenos Aires;3;tribunas
Sarmiento;SAR;G W 0 - - -;Eva Perón;Junín;22;tribunas
Aldosivi;ALD;G Y 1 - - W;José María Minella;Mar del Plata;35;ovalo
Gimnasia de Mendoza;GME;W K 1 - - R;Víctor Legrotaglie;Mendoza;12;tribunas
Estudiantes de Río Cuarto;ERC;C W 0 - - K;Antonio Candini;Río Cuarto;12;tribunas""",
arg2 = """Godoy Cruz;GOD;A W 7 A - -;Feliciano Gambarte;Godoy Cruz;14;tribunas
Colón;COL;R K 3 K - W;Brigadier López;Santa Fe;40;herradura
San Martín de Tucumán;SMT;R W 1 - - K;La Ciudadela;Tucumán;30;tribunas
Quilmes;QUI;W A 0 - W -;Centenario;Quilmes;30;ovalo
Ferro Carril Oeste;FER;D W 0 - - -;Ricardo Etcheverri;Buenos Aires;24;tribunas
San Martín de San Juan;SMS;G K 1 - - W;Ingeniero Hilario Sánchez;San Juan;19;tribunas
Gimnasia de Jujuy;GJU;C W 1 - - K;23 de Agosto;San Salvador de Jujuy;24;ovalo
Deportivo Madryn;MAD;Y K 1 - - R;Abel Sastre;Puerto Madryn;8;tribunas
Atlanta;ATL;A Y 1 - - W;León Kolbowski;Buenos Aires;14;tribunas
Chacarita Juniors;CHA;R K 1 K - W;Villa Maipú;San Martín;19;tribunas
Deportivo Morón;MOR;W R 7 - W K;Nuevo Francisco Urbano;Morón;32;ovalo
Nueva Chicago;CHI;G K 1 K - W;República de Mataderos;Buenos Aires;29;tribunas
All Boys;ALL;W K 0 - W -;Islas Malvinas;Buenos Aires;21;tribunas
Temperley;TEM;C W 0 - - K;Alfredo Beranger;Temperley;26;tribunas
Racing de Córdoba;RCO;C W 1 N - K;Miguel Sancho;Córdoba;15;tribunas
Los Andes;AND;R W 1 - - K;Eduardo Gallardón;Lomas de Zamora;36;herradura
Atlético de Rafaela;RAF;C W 3 - - K;Nuevo Monumental;Rafaela;16;tribunas
Almirante Brown;ALM;Y K 1 K - R;Fragata Sarmiento;Isidro Casanova;25;tribunas
Patronato;PAT;R K 1 K - W;Presbítero Grella;Paraná;22;tribunas
Chaco For Ever;CFE;K W 1 - - R;Juan Alberto García;Resistencia;23;tribunas
Gimnasia y Tiro;GYT;W C 1 - - K;El Gigante del Norte;Salta;24;tribunas
Almagro;ALG;1d4ea0 K 1 K - W;Tres de Febrero;José Ingenieros;19;tribunas
Tristán Suárez;TSU;A W 0 - - -;20 de Octubre;Tristán Suárez;15;tribunas
Estudiantes de Caseros;ESC;K W 1 - - R;Ciudad de Caseros;Caseros;17;tribunas
Defensores de Belgrano;DDB;R K 5 K - W;Juan Pasquale;Buenos Aires;9;tribunas
Agropecuario;AGR;G R 7 - - W;Ofelia Rosenzuaig;Carlos Casares;10;tribunas
Deportivo Maipú;MAI;R W 0 - - -;Higinio Sperdutti;Maipú;8;tribunas
Mitre de Santiago;MIT;Y K 1 K - R;Doctores Castiglione;Santiago del Estero;11;tribunas
Güemes;GUE;A R 5 - - W;Arturo Miranda;Santiago del Estero;8;tribunas
San Telmo;STE;C A 1 - - K;Osvaldo Baletto;Isla Maciel;5;tribunas
San Miguel;SMI;G W 1 - - K;Malvinas Argentinas;Los Polvorines;7;tribunas
Colegiales;CGL;A R 1 - - W;Libertarios Unidos;Munro;7;tribunas
Central Norte;CNO;K W 7 - - R;Doctor Luis Güemes;Salta;5;tribunas
Midland;MID;W A 5 - W -;Ciudad de Libertad;Libertad;9;tribunas
Ciudad Bolívar;CBO;C A 0 - - W;Municipal;Bolívar;5;tribunas
Acassuso;ACA;A W 5 - - W;La Quema;Boulogne;3;tribunas""",
arg3 = """Arsenal;ARS;C R 2 - - W;Julio Humberto Grondona;Sarandí;18;tribunas
Olimpo;OLB;Y K 1 K - R;Roberto Carminatti;Bahía Blanca;18;tribunas
Villa Dálmine;DAL;V W 0 - - -;El Coliseo de Mitre y Puccini;Campana;12;tribunas
Brown de Adrogué;BRO;C W 1 K - K;Lorenzo Arandilla;Adrogué;5;tribunas
Deportivo Merlo;DME;A W 1 - - K;José Manuel Moreno;Parque San Martín;10;tribunas
Argentino de Quilmes;ADQ;C W 1 - - K;Barranca Quilmeña;Quilmes;10;tribunas
Flandria;FLN;Y K 0 K - -;Carlos V;Jáuregui;5;tribunas
Excursionistas;EXC;W G 1 - - K;Bajo Belgrano;Buenos Aires;7;tribunas
Comunicaciones;COM;Y K 1 K - R;Alfredo Ramos;Buenos Aires;4;tribunas
UAI Urquiza;UAI;C W 1 N - K;Monumental de Villa Lynch;Villa Lynch;2;tribunas
Defensores Unidos;CAD;C W 0 - - K;Mario Losinno;Zárate;6;tribunas
Dock Sud;DOC;Y A 7 A - W;De los Inmigrantes;Dock Sud;5;tribunas
Sacachispas;SAC;V W 0 - - -;Roberto Larrosa;Buenos Aires;4;tribunas
Talleres de Remedios;TRE;R W 1 - - K;Pablo Comelli;Remedios de Escalada;16;tribunas
Argentino de Merlo;AME;W C 1 - - K;Juan Carlos Brieva;Merlo;5;tribunas
Laferrere;LAF;G W 1 - - K;José Luis Sánchez;Laferrere;11;tribunas
Villa Mitre;VMI;G W 1 K - K;El Fortín;Bahía Blanca;5;tribunas
Douglas Haig;DOU;R K 1 K - W;Miguel Morales;Pergamino;16;tribunas
Cipolletti;CIP;K W 1 - - R;La Visera de Cemento;Cipolletti;12;tribunas
Sarmiento de Resistencia;SRE;R W 0 - - -;Centenario;Resistencia;25;ovalo
Liniers;LIN;C K 2 K - W;Juan Antonio Arias;Villegas;4;tribunas
Real Pilar;RPI;K W 2 - - -;Carlos Barraza;Pilar;3;tribunas""",
bra = """Palmeiras;PAL;D W 0 W D -;Allianz Parque;San Pablo;44;anillo
Flamengo;FLA;R K 4 W - W;Maracaná;Río de Janeiro;78;ovalo
Botafogo;BOT;K W 1 K - W;Nilton Santos;Río de Janeiro;44;ovalo
Cruzeiro;CRU;A W 0 W - -;Mineirão;Belo Horizonte;61;ovalo
Fluminense;FLU;B D 1 W - W;Maracaná;Río de Janeiro;78;ovalo
Corinthians;COR;W K 0 K W -;Neo Química Arena;San Pablo;49;tribunas
São Paulo;SAO;W R 5 W W K;Morumbi;San Pablo;66;ovalo
Atlético Mineiro;CAM;K W 1 K W Y;Arena MRV;Belo Horizonte;44;anillo
Internacional;INT;R W 0 W W -;Beira-Rio;Porto Alegre;50;ovalo
Grêmio;GRE;C K 1 K W W;Arena do Grêmio;Porto Alegre;55;anillo
Bahia;BAH;W A 0 A R R;Fonte Nova;Salvador;50;herradura
Vasco da Gama;VAS;K W 2 K - -;São Januário;Río de Janeiro;21;herradura
Santos;SAN;W K 0 W W -;Vila Belmiro;Santos;16;tribunas
Bragantino;RBB;W R 0 W W -;Nabi Abi Chedid;Bragança Paulista;17;tribunas
Fortaleza;FOR;A R 4 A - W;Castelão;Fortaleza;63;ovalo
Sport Recife;SPT;R K 4 K - Y;Ilha do Retiro;Recife;26;tribunas
Ceará;CEA;K W 1 K - R;Castelão;Fortaleza;63;ovalo
Vitória;VIT;R K 4 K - W;Barradão;Salvador;30;tribunas
Juventude;JUV;G W 1 W - K;Alfredo Jaconi;Caxias do Sul;19;tribunas
Mirassol;MIR;Y G 0 G - G;Campos Maia;Mirassol;15;tribunas""",
uru = """Peñarol;PEÑ;K Y 1 K - W;Campeón del Siglo;Montevideo;40;anillo
Nacional;NAC;W A 0 - W R;Gran Parque Central;Montevideo;38;tribunas
Defensor Sporting;DSP;V W 0 K - -;Luis Franzini;Montevideo;16;tribunas
Liverpool de Montevideo;LIV;A K 1 K - W;Belvedere;Montevideo;10;tribunas
Boston River;BRV;G R 7 - - W;Campeones Olímpicos;Florida;7;tribunas
Danubio;DAN;W K 2 K W -;Jardines del Hipódromo;Montevideo;18;tribunas
Montevideo City Torque;MCT;C W 0 W - -;Centenario;Montevideo;60;ovalo
Racing de Montevideo;RMO;G W 1 K - K;Osvaldo Roberto;Montevideo;5;tribunas
Cerro Largo;CLA;W A 1 A - K;Arquitecto Ubilla;Melo;9;tribunas
Wanderers;WAN;K W 1 K - R;Alfredo Viera;Montevideo;11;tribunas
Cerro;CER;C W 1 - - K;Luis Tróccoli;Montevideo;25;tribunas
River Plate de Montevideo;RIM;W R 1 K - K;Saroldi;Montevideo;6;tribunas
Plaza Colonia;PCO;G W 1 - - K;Juan Gaspar Prandi;Colonia;5;tribunas
Miramar Misiones;MMI;K W 1 - - R;Luis Méndez Piana;Montevideo;6;tribunas
Progreso;PRO;Y R 1 - - K;Abraham Paladino;Montevideo;8;tribunas
Juventud de Las Piedras;JLP;A W 0 - - -;Martínez Monegal;Las Piedras;12;tribunas""",
chi = """Colo-Colo;CCO;W K 0 K W -;Monumental David Arellano;Santiago;43;ovalo
Universidad de Chile;UCH;A R 0 A R W;Nacional;Santiago;48;ovalo
Universidad Católica;UCA;W A 5 A W -;Claro Arena;Santiago;20;anillo
Coquimbo Unido;COQ;Y K 1 K - R;Francisco Sánchez Rumoroso;Coquimbo;18;tribunas
Palestino;PLS;W G 7 G W R;La Cisterna;Santiago;8;tribunas
Audax Italiano;AUD;G W 0 W - -;Bicentenario de La Florida;Santiago;12;anillo
Unión Española;UES;R Y 0 A - Y;Santa Laura;Santiago;19;tribunas
Huachipato;HUA;A K 1 K - W;CAP Acero;Talcahuano;10;anillo
O'Higgins;OHI;C W 0 K - K;El Teniente;Rancagua;14;tribunas
Everton de Viña;EVE;A Y 5 A - W;Sausalito;Viña del Mar;22;ovalo
Cobresal;COB;O W 0 G - -;El Cobre;El Salvador;12;tribunas
Ñublense;ÑUB;R W 0 R - -;Nelson Oyarzún;Chillán;12;anillo
Unión La Calera;ULC;R W 0 R - -;Nicolás Chahuán;La Calera;9;tribunas
Deportes La Serena;SER;B W 0 - - -;La Portada;La Serena;17;tribunas
Deportes Limache;LIM;R W 3 - - K;Gustavo Ocaranza;Limache;5;tribunas
Deportes Iquique;IQU;C W 0 - - K;Tierra de Campeones;Iquique;13;anillo""",
col = """Atlético Nacional;ANA;G W 1 W - K;Atanasio Girardot;Medellín;45;ovalo
Millonarios;MIL;A W 0 W - -;El Campín;Bogotá;36;ovalo
Junior;JUN;R W 1 A - K;Metropolitano;Barranquilla;46;ovalo
América de Cali;AME;R W 0 R - -;Pascual Guerrero;Cali;35;ovalo
Independiente Medellín;DIM;R A 0 A - W;Atanasio Girardot;Medellín;45;ovalo
Santa Fe;SFE;R W 0 W R -;El Campín;Bogotá;36;ovalo
Deportes Tolima;TOL;B Y 0 - - -;Manuel Murillo Toro;Ibagué;28;ovalo
Deportivo Cali;CAL;G W 0 W - -;Deportivo Cali;Palmira;44;ovalo
Once Caldas;ONC;W K 0 W W -;Palogrande;Manizales;31;ovalo
Atlético Bucaramanga;BUC;Y G 0 G - G;Américo Montanini;Bucaramanga;25;ovalo
Deportivo Pereira;PEI;Y R 0 R - R;Hernán Ramírez Villegas;Pereira;30;ovalo
Deportivo Pasto;PAS;R A 0 A - Y;Libertad;Pasto;20;tribunas
Águilas Doradas;AGU;X K 0 K - -;Alberto Grisales;Rionegro;14;tribunas
Fortaleza de Bogotá;FCE;R A 5 - - W;Techo;Bogotá;8;tribunas
Alianza;ALI;Y K 0 K - -;Armando Maestre;Valledupar;11;tribunas
La Equidad;EQU;G W 7 - - K;Techo;Bogotá;8;tribunas
Envigado;ENV;O G 0 G - W;Polideportivo Sur;Envigado;11;tribunas
Boyacá Chicó;CHC;C W 1 - - K;La Independencia;Tunja;20;tribunas
Llaneros;LLA;W O 0 - - -;Bello Horizonte;Villavicencio;15;tribunas
Unión Magdalena;UMA;A R 1 - - W;Sierra Nevada;Santa Marta;16;anillo""",
par = """Olimpia;OLI;W K 5 K W -;Para Uno;Asunción;22;tribunas
Cerro Porteño;CPO;R A 1 A - W;La Nueva Olla;Asunción;45;ovalo
Libertad;LIB;K W 1 K - R;La Huerta;Asunción;10;tribunas
Guaraní;GUA;Y K 1 K - R;Rogelio Livieres;Asunción;8;tribunas
Nacional de Asunción;NDA;W A 0 A R R;Arsenio Erico;Asunción;5;tribunas
Sportivo Luqueño;LUQ;Y A 1 A - R;Feliciano Cáceres;Luque;27;ovalo
Sportivo Ameliano;SAM;Y K 5 - - R;Ameliano Villeta;Villeta;8;tribunas
Sportivo Trinidense;TRI;Y A 0 A - -;Martín Torres;Asunción;3;tribunas
Recoleta;REC;Y K 7 K - R;Ricardo Gregor;Asunción;3;tribunas
General Caballero;GCA;R W 0 - - -;Ka'arendy;Juan León Mallorquín;10;tribunas
2 de Mayo;DMA;C W 0 W - K;Río Parapití;Pedro Juan Caballero;25;ovalo
Rubio Ñu;RUB;G W 1 - - K;La Arboleda;Asunción;5;tribunas""",
per = """Universitario;UNV;fbf3d9 B 0 K K B;Monumental;Lima;80;ovalo
Alianza Lima;ALL;W A 1 A - K;Alejandro Villanueva;Lima;34;ovalo
Sporting Cristal;SCR;C W 0 W - -;Alberto Gallardo;Lima;18;tribunas
Melgar;MEL;R K 3 K - W;Monumental de la UNSA;Arequipa;40;ovalo
Cusco FC;CUS;X K 0 K - -;Inca Garcilaso;Cusco;42;ovalo
Cienciano;CIE;R W 0 - - -;Inca Garcilaso;Cusco;42;ovalo
Sport Huancayo;HYO;R W 5 - - K;Huancayo;Huancayo;20;ovalo
ADT;ADT;C W 0 - - K;Unión Tarma;Tarma;9;tribunas
Deportivo Garcilaso;GAR;C W 1 - - K;Inca Garcilaso;Cusco;42;ovalo
Sport Boys;SBO;P K 0 K K K;Miguel Grau;Callao;17;tribunas
Atlético Grau;GRA;W R 0 - - -;Bernal;Bernal;7;tribunas
Los Chankas;CHK;G W 1 - - K;Los Chankas;Andahuaylas;10;tribunas
Comerciantes Unidos;CUN;A R 1 - - W;Juan Maldonado;Cutervo;12;tribunas
UTC;UTC;W B 0 - - -;Héroes de San Ramón;Cajamarca;18;tribunas
Alianza Atlético;AAS;W A 7 - - K;Campeones del 36;Sullana;12;tribunas
Juan Pablo II;JPI;W Y 0 - - A;Complejo Juan Pablo II;Chongoyape;5;tribunas""",
ecu = """Liga de Quito;LDU;W A 0 W W R;Rodrigo Paz Delgado;Quito;41;ovalo
Independiente del Valle;IDV;K A 1 K - W;Banco Guayaquil;Quito;12;anillo
Barcelona de Guayaquil;BSC;Y K 0 K - -;Monumental;Guayaquil;59;ovalo
Emelec;EME;A W 0 A - -;George Capwell;Guayaquil;40;anillo
El Nacional;ENA;R C 5 A - W;Olímpico Atahualpa;Quito;35;ovalo
Aucas;AUC;Y R 0 R - R;Gonzalo Pozo Ripalda;Quito;18;tribunas
Deportivo Cuenca;CUE;R K 0 K - W;Alejandro Serrano;Cuenca;16;tribunas
Universidad Católica de Quito;UCQ;C A 0 A - A;Olímpico Atahualpa;Quito;35;ovalo
Delfín;DEL;Y A 1 A - W;Jocay;Manta;17;tribunas
Orense;ORE;G Y 1 - - W;9 de Mayo;Machala;16;tribunas
Macará;MAC;C W 0 W - K;Bellavista;Ambato;16;ovalo
Mushuc Runa;MUS;G R 0 - - W;COAC Mushuc Runa;Ambato;8;tribunas
Técnico Universitario;TUN;R W 0 W - -;Bellavista;Ambato;16;ovalo
Libertad de Loja;LLO;O K 0 - - -;Reina del Cisne;Loja;14;ovalo""",
mex = """América;AME;f7e27a A 6 A A A;Azteca;Ciudad de México;83;ovalo
Toluca;TOL;R W 0 W R -;Nemesio Díez;Toluca;31;tribunas
Tigres;TIG;Y A 0 A Y A;Universitario;Monterrey;41;ovalo
Cruz Azul;CAZ;A W 0 A A -;Ciudad de los Deportes;Ciudad de México;34;ovalo
Monterrey;MTY;A W 1 A - -;BBVA;Monterrey;53;anillo
Guadalajara;GDL;R W 1 N N N;Akron;Guadalajara;46;anillo
Pumas;PUM;N X 0 N N -;Olímpico Universitario;Ciudad de México;58;ovalo
Pachuca;PAC;A W 1 W A R;Hidalgo;Pachuca;30;tribunas
León;LEO;G W 0 W G Y;León;León;31;ovalo
Santos Laguna;SLA;G W 4 W - K;Corona;Torreón;30;anillo
Atlas;ATS;R K 3 K - W;Jalisco;Guadalajara;55;ovalo
Necaxa;NEC;R W 1 W - K;Victoria;Aguascalientes;25;anillo
Tijuana;TIJ;R K 0 K R W;Caliente;Tijuana;27;tribunas
Atlético San Luis;ASL;R W 1 A - A;Alfonso Lastras;San Luis Potosí;25;ovalo
Querétaro;QRO;A K 0 K K W;Corregidora;Querétaro;34;ovalo
Puebla;PUE;W A 2 W - A;Cuauhtémoc;Puebla;51;ovalo
Juárez;JUA;G R 0 K - W;Olímpico Benito Juárez;Ciudad Juárez;19;ovalo
Mazatlán;MAZ;V K 0 - - -;El Encanto;Mazatlán;25;anillo""",
esp = """Barcelona;BAR;a50044 154284 1 154284 - Y;Camp Nou;Barcelona;99;ovalo
Real Madrid;RMA;W X 0 W W N;Santiago Bernabéu;Madrid;81;anillo
Atlético de Madrid;ATM;R W 1 A R A;Metropolitano;Madrid;70;anillo
Athletic Club;ATH;R W 1 K K K;San Mamés;Bilbao;53;anillo
Villarreal;VIL;Y A 0 Y Y A;La Cerámica;Villarreal;23;tribunas
Real Betis;BET;G W 1 W - K;Benito Villamarín;Sevilla;60;ovalo
Real Sociedad;RSO;A W 1 W - K;Anoeta;San Sebastián;40;anillo
Valencia;VAL;W K 0 K W -;Mestalla;Valencia;49;tribunas
Sevilla;SEV;W R 0 W K -;Ramón Sánchez-Pizjuán;Sevilla;43;ovalo
Celta;CEL;C W 0 W - R;Balaídos;Vigo;25;tribunas
Rayo Vallecano;RAY;W R 2 W W K;Vallecas;Madrid;14;herradura
Osasuna;OSA;R N 0 N - -;El Sadar;Pamplona;23;tribunas
Girona;GIR;R W 1 W - K;Montilivi;Girona;14;tribunas
Espanyol;ESP;E W 1 E - K;RCDE Stadium;Cornellá;40;anillo
Mallorca;MLL;R K 0 K K Y;Son Moix;Palma;23;anillo
Getafe;GET;A W 0 A A -;Coliseum;Getafe;16;tribunas
Alavés;ALA;A W 1 A W W;Mendizorroza;Vitoria;19;tribunas
Levante;LEV;R A 1 A - W;Ciutat de València;Valencia;26;tribunas
Elche;ELC;W G 5 W W K;Martínez Valero;Elche;33;ovalo
Real Oviedo;OVI;A W 0 W A -;Carlos Tartiere;Oviedo;30;anillo""",
ing = """Manchester City;MCI;C W 0 W C N;Etihad;Mánchester;53;anillo
Liverpool;LIV;R W 0 R R -;Anfield;Liverpool;61;tribunas
Arsenal de Londres;ARS;R W 9 W R W;Emirates;Londres;60;anillo
Chelsea;CHE;A W 0 A W -;Stamford Bridge;Londres;40;tribunas
Manchester United;MUN;R K 0 W K W;Old Trafford;Mánchester;74;tribunas
Tottenham;TOT;W N 0 N W N;Tottenham Stadium;Londres;62;anillo
Newcastle;NEW;K W 1 K K W;St James' Park;Newcastle;52;tribunas
Aston Villa;AVL;B C 9 W C C;Villa Park;Birmingham;42;tribunas
Brighton;BHA;A W 1 A W K;Amex;Brighton;31;anillo
Crystal Palace;CRY;R A 1 A - W;Selhurst Park;Londres;25;tribunas
Nottingham Forest;NFO;R W 0 W R -;City Ground;Nottingham;30;tribunas
Bournemouth;BOU;R K 1 K K W;Vitality;Bournemouth;11;tribunas
Everton;EVE;A W 0 W W -;Hill Dickinson;Liverpool;52;tribunas
Fulham;FUL;W K 0 K W -;Craven Cottage;Londres;29;tribunas
West Ham;WHU;B C 9 W - C;London Stadium;Londres;62;ovalo
Brentford;BRE;R W 1 K K K;Gtech Community;Londres;17;tribunas
Leeds;LEE;W A 0 W W -;Elland Road;Leeds;37;tribunas
Wolverhampton;WOL;O K 0 K O -;Molineux;Wolverhampton;31;tribunas
Sunderland;SUN;R W 1 K K K;Stadium of Light;Sunderland;49;anillo
Burnley;BUR;B C 9 W - C;Turf Moor;Burnley;21;tribunas""",
ita = """Inter;INT;A K 1 K K W;Giuseppe Meazza;Milán;75;caja
Napoli;NAP;E W 0 W E -;Diego Armando Maradona;Nápoles;54;ovalo
Juventus;JUV;W K 1 W W Y;Allianz Stadium;Turín;41;anillo
Milan;MIL;R K 1 W K W;Giuseppe Meazza;Milán;75;caja
Roma;ROM;8e1f2f f0bc42 0 W K -;Olímpico;Roma;70;ovalo
Atalanta;ATA;A K 1 K K W;New Balance Arena;Bérgamo;25;tribunas
Lazio;LAZ;C W 0 W - N;Olímpico;Roma;70;ovalo
Bologna;BOL;R A 1 W A W;Renato Dall'Ara;Bolonia;38;ovalo
Fiorentina;FIO;V W 0 V V -;Artemio Franchi;Florencia;43;ovalo
Como;COM;A W 0 A A -;Giuseppe Sinigaglia;Como;13;tribunas
Torino;TOR;B W 0 W B -;Olímpico Grande Torino;Turín;28;ovalo
Udinese;UDI;W K 1 W W Y;Friuli;Údine;25;anillo
Genoa;GEN;R N 3 N R W;Luigi Ferraris;Génova;33;tribunas
Parma;PAR;W K 5 W W -;Ennio Tardini;Parma;22;tribunas
Cagliari;CAG;R A 3 A - W;Unipol Domus;Cagliari;16;tribunas
Verona;VER;A Y 0 A A Y;Marcantonio Bentegodi;Verona;31;ovalo
Lecce;LEC;Y R 1 A - A;Via del Mare;Lecce;31;ovalo
Sassuolo;SAS;G K 1 K - W;Mapei Stadium;Reggio Emilia;21;tribunas
Pisa;PIS;A K 1 K - W;Arena Garibaldi;Pisa;12;ovalo
Cremonese;CRE;R H 1 - - W;Giovanni Zini;Cremona;15;tribunas""",
ale = """Bayern Múnich;BAY;R W 0 R R -;Allianz Arena;Múnich;75;anillo
Bayer Leverkusen;LEV;R K 0 K R W;BayArena;Leverkusen;30;anillo
Borussia Dortmund;BVB;ffe100 K 0 K Y -;Westfalenstadion;Dortmund;81;tribunas
RB Leipzig;RBL;W R 0 R W -;Leipzig;Leipzig;47;anillo
Eintracht Frankfurt;SGE;K R 0 K K W;Waldstadion;Fráncfort;58;anillo
Stuttgart;VFB;W R 5 W W K;Neckarstadion;Stuttgart;60;anillo
Friburgo;SCF;R K 0 K R W;Europa-Park;Friburgo;34;tribunas
Mainz;M05;R W 0 W R -;Mewa Arena;Maguncia;33;tribunas
Borussia Mönchengladbach;BMG;W G 0 W W K;Borussia-Park;Mönchengladbach;54;anillo
Wolfsburgo;WOB;L W 0 W L D;Volkswagen Arena;Wolfsburgo;30;anillo
Werder Bremen;SVW;D W 0 W D -;Weserstadion;Bremen;42;anillo
Hoffenheim;TSG;A W 0 A A -;Rhein-Neckar-Arena;Sinsheim;30;anillo
Unión Berlín;FCU;R Y 0 W R W;Alte Försterei;Berlín;22;tribunas
Augsburgo;FCA;W G 7 W W R;Augsburg Arena;Augsburgo;30;anillo
Hamburgo;HSV;W R 0 R A A;Volksparkstadion;Hamburgo;57;anillo
Colonia;KOE;W R 0 W R -;RheinEnergieStadion;Colonia;50;tribunas
St. Pauli;STP;M W 0 M M -;Millerntor;Hamburgo;29;tribunas
Heidenheim;HDH;R A 0 A R W;Voith-Arena;Heidenheim;15;tribunas""",
fra = """París Saint-Germain;PSG;N R 7 N N W;Parc des Princes;París;48;anillo
Marsella;MAR;W C 0 W W C;Vélodrome;Marsella;67;anillo
Mónaco;MON;R W 12 W R K;Louis II;Mónaco;18;ovalo
Lille;LIL;R N 0 N R W;Pierre-Mauroy;Lille;50;anillo
Lyon;LYO;W A 7 W W R;Parc OL;Lyon;59;anillo
Lens;RCL;Y R 1 R - K;Bollaert-Delelis;Lens;38;tribunas
Niza;NIC;R K 1 K K W;Allianz Riviera;Niza;36;anillo
Estrasburgo;STR;C W 0 W C -;Meinau;Estrasburgo;32;tribunas
Rennes;REN;R K 0 K R W;Roazhon Park;Rennes;29;tribunas
Brest;BRS;R W 0 W R -;Francis-Le Blé;Brest;15;tribunas
Toulouse;TOU;V W 0 V V -;Stadium de Toulouse;Toulouse;33;ovalo
Auxerre;AUX;W A 0 W W -;Abbé-Deschamps;Auxerre;18;tribunas
Nantes;NAN;Y G 0 G Y G;La Beaujoire;Nantes;35;ovalo
Angers;ANG;K W 1 K - Y;Raymond Kopa;Angers;19;tribunas
Le Havre;HAC;C N 3 N - W;Océane;Le Havre;25;anillo
Lorient;LOR;O K 0 K O -;Moustoir;Lorient;18;tribunas
Metz;MET;B W 0 W B -;Saint-Symphorien;Metz;28;tribunas
Paris FC;PFC;N C 0 N N W;Jean-Bouin;París;20;anillo""",
por = """Sporting de Lisboa;SCP;G W 4 K G K;José Alvalade;Lisboa;50;anillo
Benfica;SLB;R W 0 W R -;Da Luz;Lisboa;65;anillo
Porto;FCP;W A 1 A W K;Do Dragão;Oporto;50;anillo
Braga;BRG;R W 9 W R W;Municipal;Braga;30;dos
Vitória de Guimarães;VSC;W K 0 K W -;Afonso Henriques;Guimarães;30;tribunas
Famalicão;FAM;W A 0 W W -;Municipal;Famalicão;5;tribunas
Moreirense;MFC;G W 7 W - K;Joaquim de Almeida Freitas;Moreira de Cónegos;6;tribunas
Rio Ave;RAV;G W 1 W - K;Dos Arcos;Vila do Conde;5;tribunas
Santa Clara;SCL;R W 0 R R -;São Miguel;Ponta Delgada;12;tribunas
Estoril;EPL;Y A 0 A Y A;António Coimbra da Mota;Estoril;5;tribunas
Gil Vicente;GVI;R A 0 A R W;Cidade de Barcelos;Barcelos;12;tribunas
Casa Pia;CPA;K W 0 K K -;Pina Manique;Lisboa;3;tribunas
Nacional de Madeira;NMA;W K 1 K - R;Da Madeira;Funchal;5;tribunas
Arouca;ARO;Y A 0 A Y A;Municipal;Arouca;5;tribunas
Estrela da Amadora;AMA;G R 1 W - W;José Gomes;Amadora;9;tribunas
Alverca;ALV;A R 0 A A W;Do Ribatejo;Alverca;7;tribunas
Tondela;TON;G Y 0 G G Y;João Cardoso;Tondela;5;tribunas
AVS;AVS;R W 1 - - K;Do Aves;Vila das Aves;8;tribunas""",
hol = """PSV;PSV;R W 1 K W K;Philips Stadion;Eindhoven;35;anillo
Ajax;AJA;W R 7 W W K;Johan Cruijff Arena;Ámsterdam;55;anillo
Feyenoord;FEY;R W 3 K K K;De Kuip;Róterdam;47;ovalo
AZ Alkmaar;AZA;R W 0 W R -;AFAS Stadion;Alkmaar;19;anillo
Twente;TWE;R W 0 R R -;De Grolsch Veste;Enschede;30;anillo
Utrecht;UTR;R W 3 W - K;Galgenwaard;Utrecht;23;tribunas
Heerenveen;HEE;A W 1 W - R;Abe Lenstra;Heerenveen;27;anillo
Go Ahead Eagles;GAE;R Y 0 Y - Y;De Adelaarshorst;Deventer;10;tribunas
Groningen;GRO;G W 5 W W K;Euroborg;Groninga;22;anillo
Sparta Róterdam;SPA;R W 1 K K K;Het Kasteel;Róterdam;11;tribunas
NEC;NEC;R G 5 K - W;Goffert;Nimega;12;ovalo
Fortuna Sittard;FSI;Y G 0 G Y G;Sittard;Sittard;12;tribunas
PEC Zwolle;PEC;A W 0 W A -;MAC³PARK;Zwolle;14;tribunas
Heracles;HER;K W 1 K - R;Erve Asito;Almelo;12;tribunas
NAC Breda;NAC;Y K 2 K Y W;Rat Verlegh;Breda;19;tribunas
Excelsior;EXC;R K 1 K - W;Woudestein;Róterdam;4;tribunas
Volendam;VOL;O K 0 K O -;Kras Stadion;Volendam;7;tribunas
Telstar;TEL;W A 0 W W -;Telstar;Velsen;5;tribunas""",
sel = """Argentina;ARG;C W 1 W W K;Monumental;Buenos Aires;85;ovalo
España;ESP;R Y 0 A A Y;Metropolitano;Madrid;70;anillo
Francia;FRA;A W 0 W R -;Stade de France;Saint-Denis;80;anillo
Inglaterra;ING;W N 0 N W N;Wembley;Londres;90;anillo
Brasil;BRA;Y G 0 A W G;Maracaná;Río de Janeiro;78;ovalo
Portugal;POR;R G 0 G R Y;Da Luz;Lisboa;65;anillo
Países Bajos;HOL;O W 0 W O -;Johan Cruijff Arena;Ámsterdam;55;anillo
Alemania;ALE;W K 0 K W -;Olímpico;Berlín;74;ovalo
Italia;ITA;E W 0 W E -;Olímpico;Roma;70;ovalo
Bélgica;BEL;R K 0 R R Y;Rey Balduino;Bruselas;50;ovalo
Croacia;CRO;R W 10 W A A;Maksimir;Zagreb;25;ovalo
Uruguay;URU;C W 0 K K -;Centenario;Montevideo;60;ovalo
Colombia;COL;Y A 0 A R A;Metropolitano;Barranquilla;46;ovalo
Marruecos;MAR;R G 0 G R G;Príncipe Moulay Abdellah;Rabat;68;ovalo
Suiza;SUI;R W 0 W R -;St. Jakob-Park;Basilea;38;anillo
Japón;JAP;A W 0 W A -;Nacional;Tokio;68;ovalo
México;MEX;D W 0 W R -;Azteca;Ciudad de México;83;ovalo
Estados Unidos;USA;W R 4 A W A;SoFi;Los Ángeles;70;anillo
Senegal;SEN;W G 0 W W -;Abdoulaye Wade;Diamniadio;50;anillo
Dinamarca;DIN;R W 0 W R -;Parken;Copenhague;38;anillo
Ecuador;ECU;Y A 0 A R A;Rodrigo Paz Delgado;Quito;41;ovalo
Noruega;NOR;R N 0 W N W;Ullevaal;Oslo;28;tribunas
Turquía;TUR;R W 5 W R W;Atatürk;Estambul;76;ovalo
Austria;AUT;R W 0 W R -;Ernst Happel;Viena;50;ovalo
Paraguay;PAR;R W 1 A A A;Defensores del Chaco;Asunción;42;ovalo
Corea del Sur;COR;R K 0 K R W;Mundialista;Seúl;66;anillo
Nigeria;NGA;G W 0 W G -;Godswill Akpabio;Uyo;30;anillo
Egipto;EGI;R K 0 W K W;Internacional;El Cairo;75;ovalo
Argelia;ALG;W G 0 W W -;Nelson Mandela;Argel;40;anillo
Costa de Marfil;CIV;O G 0 W G W;Alassane Ouattara;Abiyán;60;ovalo
Ucrania;UCR;Y A 0 Y Y A;Olímpico;Kiev;70;ovalo
Polonia;POL;W R 0 R W -;Nacional;Varsovia;58;anillo
Suecia;SUE;Y A 0 A Y A;Strawberry Arena;Solna;50;anillo
Serbia;SRB;R W 0 A W -;Rajko Mitić;Belgrado;51;ovalo
Escocia;ESC;N W 0 W N -;Hampden Park;Glasgow;51;ovalo
Gales;GAL;R G 0 R R W;Ciudad de Cardiff;Cardiff;33;tribunas
Chile;CHI;R A 0 A W W;Nacional;Santiago;48;ovalo
Perú;PER;W R 2 W W R;Nacional;Lima;43;ovalo
Australia;AUS;Y G 0 G W G;Accor;Sídney;83;ovalo
Canadá;CAN;R W 0 R R -;BMO Field;Toronto;30;tribunas
Irán;IRN;W R 0 W W -;Azadi;Teherán;78;ovalo
Ghana;GHA;W K 0 W W -;Baba Yara;Kumasi;40;ovalo
Camerún;CMR;G R 0 R Y Y;Olembé;Yaundé;60;anillo
Túnez;TUN;R W 0 W R -;Radès;Túnez;60;ovalo
Venezuela;VEN;B W 0 B B -;Monumental;Maturín;51;ovalo
Bolivia;BOL;G W 0 W G -;Hernando Siles;La Paz;41;ovalo
Costa Rica;CRC;R A 0 A W W;Nacional;San José;35;anillo
Arabia Saudita;KSA;G W 0 G G -;Rey Fahd;Riad;58;anillo""",
}

const EXTRAS := ["c3", "short", "medias", "tinta"]
static var _todos: Array = []
static var _de_liga := {}


static func _color(t: String) -> String:
	return TINTAS.get(t, t)


static func leer(linea: String) -> Dictionary:
	var p := linea.split(";")
	var k := p[2].split(" ")
	var e := {nombre = p[0], sigla = p[1], c1 = _color(k[0]), c2 = _color(k[1]), dibujo = int(k[2]), estadio = p[3], ciudad = p[4], cabe = int(p[5]), forma = p[6]}
	for i in 3:
		if k.size() > 3 + i and k[3 + i] != "-":
			e[["short", "medias", "tinta"][i]] = _color(k[3 + i])
	return e


static func _armar() -> void:
	if not _todos.is_empty():
		return
	for l: Dictionary in LIGAS:
		var filas: PackedStringArray = TEXTO[l.id].split("\n")
		var ids := []
		var simbolos: PackedStringArray = Escudos.DE_CADA_UNO[l.id].split(" ")
		for i in filas.size():
			var e := leer(filas[i])
			e.liga = l.id
			e.id = _todos.size()
			e.simbolo = simbolos[i]
			e.marco = Escudos.marco_de(e.nombre)
			e.fuerza = roundi(lerpf(l.fuerza[1], l.fuerza[0], pow(i / maxf(1.0, filas.size() - 1.0), 0.85)))
			ids.append(_todos.size())
			_todos.append(e)
		_de_liga[l.id] = ids


## Copia nueva de todos los equipos; el número de cada uno es su posición.
static func todos() -> Array:
	_armar()
	return _todos.duplicate(true)


static func original(id: int) -> Dictionary:
	_armar()
	return _todos[id]


static func cuantos() -> int:
	_armar()
	return _todos.size()


static func de_liga(id: String) -> Array:
	_armar()
	return _de_liga[id].duplicate()


static func liga(id: String) -> Dictionary:
	for l: Dictionary in LIGAS:
		if l.id == id:
			return l
	return {}


## Ligas de un país, de la más alta a la más baja.
static func ligas_de(pais: String) -> Array:
	return LIGAS.filter(func(l): return l.pais == pais)


static func paises() -> Array:
	var out := []
	for l: Dictionary in LIGAS:
		if l.pais != "" and not l.pais in out:
			out.append(l.pais)
	return out


## El nombre como lo grita la tribuna: corto, sin ciudad ni "Club Atlético".
static func grito(nombre: String) -> String:
	const APODOS := {"Boca Juniors": "Boca", "River Plate": "River", "Newell's Old Boys": "Niuels", "Argentinos Juniors": "Argentinos", "Gimnasia La Plata": "Gimnasia", "Independiente Rivadavia": "Independiente",
		"Vélez Sarsfield": "Vélez", "Rosario Central": "Central", "Chacarita Juniors": "Chacarita", "Ferro Carril Oeste": "Ferro", "Costa de Marfil": "Costa de Marfil", "Montevideo City Torque": "Torque", "Defensa y Justicia": "Defensa", "All Boys": "Olbois"}
	nombre = nombre.get_slice(" (", 0)
	if APODOS.has(nombre):
		return APODOS[nombre]
	for corte: String in [" de ", " del "]:
		if nombre.find(corte) > 4:
			nombre = nombre.left(nombre.find(corte))
	for sobra: String in ["Deportivo ", "Atlético ", "Sportivo ", "Real ", "Club ", "Sport ", "CD ", "CA "]:
		if nombre.begins_with(sobra) and nombre.length() - sobra.length() > 3 and nombre not in ["Real Madrid", "Real Sociedad"]:
			nombre = nombre.trim_prefix(sobra)
	return nombre


static func buscar(nombre: String) -> int:
	_armar()
	for i in _todos.size():
		if _todos[i].nombre == nombre:
			return i
	return -1


# --- Camisetas que no se confunden ---

static func _lejos_de(a: String, b: String) -> float:
	var x := Color(a)
	var y := Color(b)
	return Vector3(x.r - y.r, x.g - y.g, x.b - y.b).length()


## Los colores que ocupan buena parte de la camiseta: uno si es lisa, dos si es a bastones, aros o mitades.
static func _se_ven(club: Dictionary) -> Array:
	return [club.c1] if int(club.get("dibujo", 0)) in [0, 9] else [club.c1, club.c2]


static func _parecido(unos: Array, otros: Array) -> float:
	var menor := 9.0
	for a: String in unos:
		for b: String in otros:
			menor = minf(menor, _lejos_de(a, b))
	return menor


## Si las dos camisetas se confunden, el rival usa la alternativa: lisa, con uno de sus colores si alcanza para distinguirse.
static func alternativa(mio: Dictionary, otro: Dictionary) -> Dictionary:
	var yo := _se_ven(mio)
	if _parecido(yo, _se_ven(otro)) > 0.42:
		return otro
	var out := otro.duplicate()
	out.escudo = otro # la camiseta cambia; el escudo no
	for k in Liga.EXTRAS:
		out.erase(k)
	out.dibujo = 0
	out.c1 = ""
	for c: String in [otro.c2, otro.c1]:
		if _parecido(yo, [c]) > 0.6:
			out.c1 = c
			break
	if out.c1 == "":
		var mayor := -1.0
		for c: String in ["f4f4f0", "20222a", "e23b2e", "ffd23f", "3dc4ff"]:
			if _parecido(yo, [c]) > mayor:
				mayor = _parecido(yo, [c])
				out.c1 = c
	out.c2 = otro.c1 if _lejos_de(otro.c1, out.c1) > 0.4 else (otro.c2 if _lejos_de(otro.c2, out.c1) > 0.4 else ("20222a" if Color(out.c1).get_luminance() > 0.5 else "f4f4f0"))
	return out
