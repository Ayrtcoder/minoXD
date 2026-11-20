/// Catálogo ficticio de un minimarket peruano para la demo (RF-31).
///
/// Cada entrada se multiplica por sus variantes (sabores) y tamaños:
/// "Yogurt Gloria" × [Fresa, Durazno] × [1 L, 180 g] = 4 productos.
/// Los precios de venta están en céntimos. Los códigos de barras se generan
/// al azar (prefijo 775 de Perú): son inventados, no los reales de cada marca.
library;

import 'package:mino_shared/mino_shared.dart';

class ProductoDemo {
  const ProductoDemo(
    this.categoria,
    this.nombre,
    this.tamanos, {
    this.variantes = const [''],
    this.unidad = Unidad.unidad,
    this.vidaUtilDias,
    this.sinCodigo = false,
    this.minimo = 6,
  });

  final String categoria;
  final String nombre;
  final List<String> variantes;

  /// (tamaño, precio de venta en céntimos)
  final List<(String, int)> tamanos;
  final Unidad unidad;

  /// Días que dura desde que llega. `null` = no vence (limpieza, etc.).
  final int? vidaUtilDias;

  /// Productos a granel o de panadería: sin código de barras (RF-06).
  final bool sinCodigo;

  /// Stock mínimo, en la unidad del producto (unidades o kg).
  final int minimo;
}

const _ab = 'Abarrotes';
const _be = 'Bebidas';
const _la = 'Lácteos';
const _li = 'Limpieza';
const _sn = 'Snacks y golosinas';
const _cp = 'Cuidado personal';
const _pa = 'Panadería';
const _fv = 'Frutas y verduras';
const _em = 'Embutidos';

const categoriasDemo = [_ab, _be, _la, _li, _sn, _cp, _pa, _fv, _em];

const proveedoresDemo = [
  ('Distribuidora Los Andes SAC', '987 654 321'),
  ('Bebidas del Pacífico EIRL', '976 543 210'),
  ('Lácteos del Valle SAC', '965 432 109'),
  ('Comercial Mayorista Lima', '954 321 098'),
  ('Panadería La Espiga', '943 210 987'),
  ('Mercado Mayorista N.° 2 (frutas)', '932 109 876'),
];

const _gaseosa = [('500 ml', 250), ('1 L', 450), ('1.5 L', 650), ('3 L', 1100)];
const _cerveza = [('lata 355 ml', 450), ('botella 620 ml', 800)];

const catalogoDemo = <ProductoDemo>[
  // ------------------------------------------------------------- Bebidas
  ProductoDemo(_be, 'Inca Kola', _gaseosa, vidaUtilDias: 180, minimo: 12),
  ProductoDemo(_be, 'Coca-Cola', _gaseosa, vidaUtilDias: 180, minimo: 12),
  ProductoDemo(_be, 'Coca-Cola sin azúcar', [('500 ml', 250), ('1.5 L', 650)], vidaUtilDias: 180),
  ProductoDemo(_be, 'Fanta', [('500 ml', 250), ('1.5 L', 600)],
      variantes: ['Naranja', 'Kola Inglesa'], vidaUtilDias: 180),
  ProductoDemo(_be, 'Sprite', [('500 ml', 250), ('1.5 L', 600)], vidaUtilDias: 180),
  ProductoDemo(_be, 'Pepsi', [('500 ml', 200), ('1.5 L', 500), ('3 L', 900)], vidaUtilDias: 180),
  ProductoDemo(_be, 'Guaraná', [('500 ml', 200), ('1.5 L', 500)], vidaUtilDias: 180),
  ProductoDemo(_be, 'Concordia', [('500 ml', 180), ('3 L', 700)],
      variantes: ['Piña', 'Naranja', 'Fresa'], vidaUtilDias: 180),
  ProductoDemo(_be, 'Cifrut', [('500 ml', 150), ('3 L', 600)],
      variantes: ['Citrus Punch', 'Fruit Punch'], vidaUtilDias: 120),
  ProductoDemo(_be, 'Agua San Luis', [('625 ml', 150), ('2.5 L', 350)],
      variantes: ['sin gas', 'con gas'], vidaUtilDias: 365, minimo: 12),
  ProductoDemo(_be, 'Agua Cielo', [('625 ml', 120), ('2.5 L', 300), ('7 L', 800)],
      vidaUtilDias: 365),
  ProductoDemo(_be, 'Frugos', [('235 ml', 150), ('1 L', 450)],
      variantes: ['Durazno', 'Manzana', 'Naranja'], vidaUtilDias: 120),
  ProductoDemo(_be, 'Pulp', [('315 ml', 150)], variantes: ['Durazno', 'Mango'], vidaUtilDias: 120),
  ProductoDemo(_be, 'Gatorade', [('500 ml', 350)],
      variantes: ['Mandarina', 'Uva', 'Maracuyá'], vidaUtilDias: 240),
  ProductoDemo(_be, 'Sporade', [('500 ml', 250)],
      variantes: ['Tropical', 'Mandarina', 'Uva'], vidaUtilDias: 240),
  ProductoDemo(_be, 'Volt', [('300 ml', 200)], variantes: ['Maca', 'Ginseng'], vidaUtilDias: 240),
  ProductoDemo(_be, 'Red Bull', [('250 ml', 650)], vidaUtilDias: 365, minimo: 4),
  ProductoDemo(_be, 'Cerveza Pilsen Callao', [('lata 355 ml', 400), ('botella 630 ml', 700)],
      vidaUtilDias: 180, minimo: 12),
  ProductoDemo(_be, 'Cerveza Cristal', [('lata 355 ml', 380), ('botella 650 ml', 650)],
      vidaUtilDias: 180, minimo: 12),
  ProductoDemo(_be, 'Cerveza Cusqueña', _cerveza,
      variantes: ['Dorada', 'Negra', 'Trigo'], vidaUtilDias: 180),
  ProductoDemo(_be, 'Té frío Lipton', [('500 ml', 300)],
      variantes: ['Limón', 'Durazno'], vidaUtilDias: 180),
  ProductoDemo(_be, 'Chicha morada Gloria', [('1 L', 500)], vidaUtilDias: 60),

  // ------------------------------------------------------------- Lácteos
  ProductoDemo(_la, 'Leche evaporada Gloria', [('lata 400 g', 420), ('lata 170 g', 220)],
      variantes: ['Entera', 'Light', 'Sin lactosa'], vidaUtilDias: 300, minimo: 24),
  ProductoDemo(_la, 'Leche evaporada Laive', [('lata 400 g', 400)],
      variantes: ['Entera', 'Light', 'Sin lactosa'], vidaUtilDias: 300),
  ProductoDemo(_la, 'Leche Ideal Amanecer', [('lata 400 g', 330)], vidaUtilDias: 300),
  ProductoDemo(_la, 'Leche UHT Gloria', [('1 L', 520)],
      variantes: ['Entera', 'Deslactosada'], vidaUtilDias: 90),
  ProductoDemo(_la, 'Yogurt Gloria', [('1 L', 680), ('180 g', 250)],
      variantes: ['Fresa', 'Durazno', 'Vainilla', 'Lúcuma'], vidaUtilDias: 25),
  ProductoDemo(_la, 'Yogurt Laive', [('1 L', 650)], variantes: ['Fresa', 'Durazno'], vidaUtilDias: 25),
  ProductoDemo(_la, 'Battimix Gloria', [('vaso 150 g', 300)],
      variantes: ['Fresa', 'Chocolate'], vidaUtilDias: 20),
  ProductoDemo(_la, 'Mantequilla Laive con sal', [('200 g', 980), ('100 g', 550)], vidaUtilDias: 60),
  ProductoDemo(_la, 'Queso fresco', [('', 2400)],
      unidad: Unidad.kg, vidaUtilDias: 10, sinCodigo: true, minimo: 2),
  ProductoDemo(_la, 'Queso edam Laive', [('200 g', 1150)], vidaUtilDias: 45, minimo: 3),
  ProductoDemo(_la, 'Queso mozzarella Bonlé', [('250 g', 1300)], vidaUtilDias: 45, minimo: 3),
  ProductoDemo(_la, 'Margarina Manty', [('250 g', 450)], vidaUtilDias: 120),

  // ----------------------------------------------------------- Abarrotes
  ProductoDemo(_ab, 'Arroz Costeño', [('750 g', 450), ('5 kg', 2490)],
      variantes: ['Extra', 'Graneadito'], vidaUtilDias: 365, minimo: 10),
  ProductoDemo(_ab, 'Arroz Paisana extra', [('750 g', 420), ('5 kg', 2290)], vidaUtilDias: 365),
  ProductoDemo(_ab, 'Arroz a granel', [('', 380)],
      unidad: Unidad.kg, vidaUtilDias: 365, sinCodigo: true, minimo: 10),
  ProductoDemo(_ab, 'Azúcar rubia Cartavio', [('1 kg', 420), ('5 kg', 2000)], vidaUtilDias: 540),
  ProductoDemo(_ab, 'Azúcar blanca Dulfina', [('1 kg', 500)], vidaUtilDias: 540),
  ProductoDemo(_ab, 'Azúcar rubia a granel', [('', 380)],
      unidad: Unidad.kg, vidaUtilDias: 540, sinCodigo: true, minimo: 10),
  ProductoDemo(_ab, 'Aceite Primor', [('1 L', 1090), ('500 ml', 600)],
      variantes: ['Clásico', 'Premium'], vidaUtilDias: 365),
  ProductoDemo(_ab, 'Aceite Cocinero', [('1 L', 950)], vidaUtilDias: 365),
  ProductoDemo(_ab, 'Aceite Sao', [('1 L', 990)], vidaUtilDias: 365),
  ProductoDemo(_ab, 'Fideos Don Vittorio', [('500 g', 450)],
      variantes: ['Spaghetti', 'Tallarín', 'Canuto', 'Codito'], vidaUtilDias: 540),
  ProductoDemo(_ab, 'Fideos Molitalia', [('500 g', 380)],
      variantes: ['Spaghetti', 'Tallarín', 'Cabello de ángel'], vidaUtilDias: 540),
  ProductoDemo(_ab, 'Fideos Lavaggi', [('500 g', 350)],
      variantes: ['Spaghetti', 'Tornillo'], vidaUtilDias: 540),
  ProductoDemo(_ab, 'Atún Florida', [('lata 140 g', 650)],
      variantes: ['en trozos', 'filete', 'en agua'], vidaUtilDias: 900),
  ProductoDemo(_ab, 'Atún Campomar en trozos', [('lata 170 g', 450)], vidaUtilDias: 900),
  ProductoDemo(_ab, 'Filete de atún A1', [('lata 170 g', 700)], vidaUtilDias: 900),
  ProductoDemo(_ab, 'Sardinas en salsa de tomate', [('lata 425 g', 650)], vidaUtilDias: 900),
  ProductoDemo(_ab, 'Sal de mesa Emsal', [('1 kg', 150)], vidaUtilDias: 1000),
  ProductoDemo(_ab, 'Sal marina', [('1 kg', 180)], vidaUtilDias: 1000),
  ProductoDemo(_ab, 'Lentejas a granel', [('', 750)],
      unidad: Unidad.kg, vidaUtilDias: 365, sinCodigo: true, minimo: 5),
  ProductoDemo(_ab, 'Frejol canario a granel', [('', 950)],
      unidad: Unidad.kg, vidaUtilDias: 365, sinCodigo: true, minimo: 5),
  ProductoDemo(_ab, 'Garbanzo a granel', [('', 800)],
      unidad: Unidad.kg, vidaUtilDias: 365, sinCodigo: true, minimo: 3),
  ProductoDemo(_ab, 'Arveja partida a granel', [('', 600)],
      unidad: Unidad.kg, vidaUtilDias: 365, sinCodigo: true, minimo: 3),
  ProductoDemo(_ab, 'Avena Quaker', [('900 g', 1250), ('380 g', 590)], vidaUtilDias: 300),
  ProductoDemo(_ab, 'Avena 3 Ositos', [('300 g', 350)],
      variantes: ['Clásica', 'con quinua'], vidaUtilDias: 300),
  ProductoDemo(_ab, 'Harina Blanca Flor', [('1 kg', 550)],
      variantes: ['preparada', 'sin preparar'], vidaUtilDias: 240),
  ProductoDemo(_ab, 'Café Altomayo instantáneo', [('50 g', 1100)], vidaUtilDias: 540, minimo: 4),
  ProductoDemo(_ab, 'Nescafé Kirma', [('50 g', 900)], vidaUtilDias: 540, minimo: 4),
  ProductoDemo(_ab, 'Nescafé Tradición', [('50 g', 1050)], vidaUtilDias: 540, minimo: 4),
  ProductoDemo(_ab, 'Infusión Herbi', [('caja 25 sobres', 300)],
      variantes: ['Manzanilla', 'Anís', 'Té puro'], vidaUtilDias: 540, minimo: 4),
  ProductoDemo(_ab, 'Leche condensada Nestlé', [('lata 393 g', 650)], vidaUtilDias: 365),
  ProductoDemo(_ab, 'Mayonesa Alacena', [('100 g', 350), ('475 g', 1100)], vidaUtilDias: 180),
  ProductoDemo(_ab, 'Ketchup Alacena', [('100 g', 300)], vidaUtilDias: 180),
  ProductoDemo(_ab, 'Mostaza Alacena', [('100 g', 280)], vidaUtilDias: 180),
  ProductoDemo(_ab, 'Ají Tarí Alacena', [('85 g', 350)], vidaUtilDias: 180),
  ProductoDemo(_ab, 'Crema de rocoto Uchucuta', [('85 g', 350)], vidaUtilDias: 180),
  ProductoDemo(_ab, 'Sillao Kikko', [('500 ml', 400)], vidaUtilDias: 540),
  ProductoDemo(_ab, 'Vinagre tinto Venturo', [('500 ml', 300)], vidaUtilDias: 720),
  ProductoDemo(_ab, 'Sopa instantánea Ajinomen', [('85 g', 150)],
      variantes: ['Gallina', 'Carne', 'Oriental'], vidaUtilDias: 240, minimo: 12),
  ProductoDemo(_ab, 'Sazonador Sibarita', [('sobre 31 g', 50)],
      variantes: ['Ajo', 'Comino', 'Pimienta'], vidaUtilDias: 365, minimo: 12),
  ProductoDemo(_ab, 'Sazonador Aji-no-moto', [('sobre 100 g', 250)], vidaUtilDias: 720),
  ProductoDemo(_ab, 'Gelatina Universal', [('150 g', 280)],
      variantes: ['Fresa', 'Piña', 'Naranja'], vidaUtilDias: 365),
  ProductoDemo(_ab, 'Mazamorra morada Universal', [('150 g', 350)], vidaUtilDias: 365),
  ProductoDemo(_ab, 'Huevos rosados a granel', [('', 950)],
      unidad: Unidad.kg, vidaUtilDias: 21, sinCodigo: true, minimo: 5),
  ProductoDemo(_ab, 'Huevos La Calera', [('bandeja x30', 2600)], vidaUtilDias: 21, minimo: 3),

  // -------------------------------------------------- Snacks y golosinas
  ProductoDemo(_sn, "Papas Lay's", [('42 g', 200), ('160 g', 650)],
      variantes: ['Clásicas', 'Limón'], vidaUtilDias: 120, minimo: 10),
  ProductoDemo(_sn, 'Doritos', [('45 g', 200)], variantes: ['Queso', 'Picante'], vidaUtilDias: 120),
  ProductoDemo(_sn, 'Cheese Tris', [('42 g', 150)], vidaUtilDias: 120),
  ProductoDemo(_sn, 'Cuates picantes', [('50 g', 100)], vidaUtilDias: 120),
  ProductoDemo(_sn, 'Chifles Inka Chips', [('90 g', 400)],
      variantes: ['Clásico', 'Picante'], vidaUtilDias: 120),
  ProductoDemo(_sn, 'Piqueo Snax', [('45 g', 200)], vidaUtilDias: 120),
  ProductoDemo(_sn, 'Tortees picantes', [('45 g', 200)], vidaUtilDias: 120),
  ProductoDemo(_sn, 'Karinto maní salado', [('40 g', 150)], vidaUtilDias: 150),
  ProductoDemo(_sn, 'Galletas Soda Field', [('paquete x6', 300)],
      unidad: Unidad.paquete, vidaUtilDias: 180),
  ProductoDemo(_sn, 'Galletas Casino', [('paquete x6', 350)],
      variantes: ['Fresa', 'Menta', 'Chocolate'], unidad: Unidad.paquete, vidaUtilDias: 180),
  ProductoDemo(_sn, 'Galletas Oreo', [('paquete x6', 450)],
      unidad: Unidad.paquete, vidaUtilDias: 180),
  ProductoDemo(_sn, 'Galletas Morochas', [('paquete x6', 450)],
      unidad: Unidad.paquete, vidaUtilDias: 180),
  ProductoDemo(_sn, 'Galletas Glacitas', [('paquete x6', 400)],
      unidad: Unidad.paquete, vidaUtilDias: 180),
  ProductoDemo(_sn, 'Galletas Rellenitas', [('paquete x6', 300)],
      variantes: ['Chocolate', 'Coco'], unidad: Unidad.paquete, vidaUtilDias: 180),
  ProductoDemo(_sn, 'Galletas Margarita', [('paquete x6', 350)],
      unidad: Unidad.paquete, vidaUtilDias: 180),
  ProductoDemo(_sn, 'Galletas Charada', [('paquete x6', 350)],
      unidad: Unidad.paquete, vidaUtilDias: 180),
  ProductoDemo(_sn, 'Galletas Ritz', [('paquete x6', 450)],
      unidad: Unidad.paquete, vidaUtilDias: 180),
  ProductoDemo(_sn, 'Galletas Picaras', [('30 g', 120)], vidaUtilDias: 180),
  ProductoDemo(_sn, 'Chocolate Sublime', [('30 g', 150)],
      variantes: ['clásico', 'almendras'], vidaUtilDias: 240, minimo: 12),
  ProductoDemo(_sn, "Chocolate Triángulo D'Onofrio", [('30 g', 250)], vidaUtilDias: 240),
  ProductoDemo(_sn, 'Chocolate Princesa', [('30 g', 200)], vidaUtilDias: 240),
  ProductoDemo(_sn, 'Chocolate Cua Cua', [('28 g', 100)], vidaUtilDias: 240),
  ProductoDemo(_sn, 'Chocman', [('34 g', 100)], vidaUtilDias: 240),
  ProductoDemo(_sn, 'Wafer Nik', [('30 g', 100)], variantes: ['Fresa', 'Chocolate'], vidaUtilDias: 240),
  ProductoDemo(_sn, 'Caramelos Frunas', [('paquete', 120)],
      unidad: Unidad.paquete, vidaUtilDias: 365),
  ProductoDemo(_sn, 'Chicle Trident', [('5 und', 200)],
      variantes: ['Menta', 'Hierbabuena', 'Sandía'], vidaUtilDias: 365),
  ProductoDemo(_sn, 'Caramelos Halls', [('barra', 200)],
      variantes: ['Menta', 'Cereza'], vidaUtilDias: 365),
  ProductoDemo(_sn, 'Chupetín Globopop', [('und', 50)], vidaUtilDias: 365, minimo: 20),

  // ------------------------------------------------------------ Limpieza
  ProductoDemo(_li, 'Detergente Bolívar', [('850 g', 1250), ('350 g', 600)]),
  ProductoDemo(_li, 'Detergente Opal Ultra', [('850 g', 990), ('350 g', 450)]),
  ProductoDemo(_li, 'Detergente Ariel', [('450 g', 790), ('850 g', 1450)]),
  ProductoDemo(_li, 'Detergente Ace limón', [('350 g', 500)]),
  ProductoDemo(_li, 'Detergente Sapolio', [('450 g', 450)]),
  ProductoDemo(_li, 'Lejía Clorox', [('1 L', 450)], variantes: ['Original', 'Ropa color']),
  ProductoDemo(_li, 'Lejía Sapolio', [('1 L', 380)]),
  ProductoDemo(_li, 'Lavavajilla Ayudín', [('pote 500 g', 650)], variantes: ['Limón', 'Toronja']),
  ProductoDemo(_li, 'Lavavajilla Sapolio', [('pote 450 g', 500)]),
  ProductoDemo(_li, 'Papel higiénico Elite', [('x4', 650), ('x12', 1890)], unidad: Unidad.paquete),
  ProductoDemo(_li, 'Papel higiénico Suave', [('x4', 600), ('x20', 2590)], unidad: Unidad.paquete),
  ProductoDemo(_li, 'Papel higiénico Paracas', [('x4', 450)], unidad: Unidad.paquete),
  ProductoDemo(_li, 'Papel toalla Elite', [('x2', 690)], unidad: Unidad.paquete),
  ProductoDemo(_li, 'Jabón para ropa Bolívar', [('barra 210 g', 300)]),
  ProductoDemo(_li, 'Jabón para ropa Marsella', [('barra 220 g', 280)]),
  ProductoDemo(_li, 'Limpiatodo Poett', [('900 ml', 650)], variantes: ['Lavanda', 'Bebé']),
  ProductoDemo(_li, 'Limpiatodo Sapolio', [('900 ml', 450)]),
  ProductoDemo(_li, 'Esponja Scotch-Brite', [('und', 250)]),
  ProductoDemo(_li, 'Virulana', [('paquete x10', 250)], unidad: Unidad.paquete),
  ProductoDemo(_li, 'Bolsas para basura', [('paquete x10', 350)], unidad: Unidad.paquete),
  ProductoDemo(_li, 'Suavizante Suavitel', [('800 ml', 850)]),
  ProductoDemo(_li, 'Insecticida Raid', [('360 ml', 1590)], minimo: 3),

  // ---------------------------------------------------- Cuidado personal
  ProductoDemo(_cp, 'Jabón Camay', [('125 g', 300)], variantes: ['Clásico', 'Rosa']),
  ProductoDemo(_cp, 'Jabón Protex', [('110 g', 350)], variantes: ['Avena', 'Limpieza profunda']),
  ProductoDemo(_cp, 'Jabón Neko', [('125 g', 330)]),
  ProductoDemo(_cp, 'Champú Head & Shoulders', [('375 ml', 1900), ('sachet 10 ml', 100)],
      vidaUtilDias: 900, minimo: 3),
  ProductoDemo(_cp, 'Champú Sedal', [('340 ml', 1350)],
      variantes: ['Ceramidas', 'Rizos'], vidaUtilDias: 900, minimo: 3),
  ProductoDemo(_cp, 'Pasta dental Colgate', [('90 g', 450)],
      variantes: ['Total 12', 'Triple acción'], vidaUtilDias: 720),
  ProductoDemo(_cp, 'Pasta dental Dento', [('75 ml', 350)], vidaUtilDias: 720),
  ProductoDemo(_cp, 'Cepillo dental Colgate', [('und', 350)], minimo: 3),
  ProductoDemo(_cp, 'Desodorante Rexona', [('150 ml', 1200)], variantes: ['Men', 'Women'], minimo: 3),
  ProductoDemo(_cp, 'Toallas higiénicas Nosotras', [('x10', 450)], unidad: Unidad.paquete),
  ProductoDemo(_cp, 'Pañales Huggies', [('x10', 2290)],
      variantes: ['talla M', 'talla G'], unidad: Unidad.paquete, minimo: 3),
  ProductoDemo(_cp, 'Máquina de afeitar Gillette Prestobarba', [('und', 350)], minimo: 4),

  // ------------------------------------------------------------ Panadería
  ProductoDemo(_pa, 'Pan francés', [('und', 20)], vidaUtilDias: 2, sinCodigo: true, minimo: 50),
  ProductoDemo(_pa, 'Pan de yema', [('und', 30)], vidaUtilDias: 2, sinCodigo: true, minimo: 30),
  ProductoDemo(_pa, 'Pan ciabatta', [('und', 50)], vidaUtilDias: 2, sinCodigo: true, minimo: 20),
  ProductoDemo(_pa, 'Pan de molde Bimbo', [('450 g', 850)],
      variantes: ['Blanco', 'Integral'], vidaUtilDias: 12, minimo: 3),
  ProductoDemo(_pa, 'Tostadas Bimbo', [('230 g', 650)], vidaUtilDias: 90, minimo: 3),
  ProductoDemo(_pa, "Panetón D'Onofrio", [('caja 900 g', 2990)], vidaUtilDias: 120, minimo: 3),
  ProductoDemo(_pa, 'Panetón Todinno', [('bolsa 900 g', 1990)], vidaUtilDias: 120, minimo: 3),
  ProductoDemo(_pa, 'Keke de vainilla', [('und', 1200)], vidaUtilDias: 5, sinCodigo: true, minimo: 2),

  // ---------------------------------------------------- Frutas y verduras
  ProductoDemo(_fv, 'Plátano de seda', [('', 350)],
      unidad: Unidad.kg, vidaUtilDias: 6, sinCodigo: true, minimo: 5),
  ProductoDemo(_fv, 'Papa blanca', [('', 250)],
      unidad: Unidad.kg, vidaUtilDias: 20, sinCodigo: true, minimo: 10),
  ProductoDemo(_fv, 'Papa amarilla', [('', 450)],
      unidad: Unidad.kg, vidaUtilDias: 15, sinCodigo: true, minimo: 5),
  ProductoDemo(_fv, 'Cebolla roja', [('', 300)],
      unidad: Unidad.kg, vidaUtilDias: 20, sinCodigo: true, minimo: 5),
  ProductoDemo(_fv, 'Tomate', [('', 400)],
      unidad: Unidad.kg, vidaUtilDias: 7, sinCodigo: true, minimo: 5),
  ProductoDemo(_fv, 'Limón', [('', 600)],
      unidad: Unidad.kg, vidaUtilDias: 10, sinCodigo: true, minimo: 3),
  ProductoDemo(_fv, 'Manzana delicia', [('', 550)],
      unidad: Unidad.kg, vidaUtilDias: 15, sinCodigo: true, minimo: 3),
  ProductoDemo(_fv, 'Naranja para jugo', [('', 300)],
      unidad: Unidad.kg, vidaUtilDias: 12, sinCodigo: true, minimo: 5),
  ProductoDemo(_fv, 'Zanahoria', [('', 250)],
      unidad: Unidad.kg, vidaUtilDias: 15, sinCodigo: true, minimo: 3),
  ProductoDemo(_fv, 'Palta fuerte', [('', 900)],
      unidad: Unidad.kg, vidaUtilDias: 5, sinCodigo: true, minimo: 2),
  ProductoDemo(_fv, 'Camote amarillo', [('', 250)],
      unidad: Unidad.kg, vidaUtilDias: 20, sinCodigo: true, minimo: 3),
  ProductoDemo(_fv, 'Ajo pelado', [('bolsa 100 g', 300)], vidaUtilDias: 15, minimo: 5),

  // ------------------------------------------------------------ Embutidos
  ProductoDemo(_em, 'Hot dog San Fernando', [('paquete 240 g', 650)],
      variantes: ['Clásico', 'de pollo'], vidaUtilDias: 30, minimo: 4),
  ProductoDemo(_em, 'Jamonada Laive', [('', 2200)],
      unidad: Unidad.kg, vidaUtilDias: 20, sinCodigo: true, minimo: 1),
  ProductoDemo(_em, 'Jamón inglés', [('', 4200)],
      unidad: Unidad.kg, vidaUtilDias: 20, sinCodigo: true, minimo: 1),
  ProductoDemo(_em, 'Chorizo parrillero', [('paquete x5', 1290)], vidaUtilDias: 30, minimo: 3),
  ProductoDemo(_em, 'Salchicha Huacho', [('paquete 250 g', 1100)], vidaUtilDias: 30, minimo: 3),
];
