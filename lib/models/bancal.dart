import 'ciclo.dart';

class Bancal {
  final int id;
  final String nombre;
  final int ubicacionId;
  final String estado; // 'libre' o 'ocupado'
  final String cultivoActual;
  final String notas;
  final double ancho;
  final double largo;
  final double area;
  final String? tipoSuelo;
  final String? sistemaRiego;
  final List<Ciclo> ciclos;

  Bancal({
    required this.id,
    required this.nombre,
    required this.ubicacionId,
    required this.estado,
    required this.cultivoActual,
    required this.notas,
    required this.ancho,
    required this.largo,
    required this.area,
    this.tipoSuelo,
    this.sistemaRiego,
    this.ciclos = const [],
  });

  factory Bancal.fromJson(Map<String, dynamic> json) {
    final double anchoM = _toDouble(json['ancho_m']) ?? 0.0;
    final double largoM = _toDouble(json['largo_m']) ?? 0.0;
    // Calculate area: (largo * ancho)
    final double calculatedArea = anchoM * largoM;

    return Bancal(
      id: json['id'] is int ? json['id'] : int.parse(json['id']?.toString() ?? '0'),
      nombre: json['nombre']?.toString() ?? 'Bancal sin nombre',
      ubicacionId: json['ubicacion_id'] is int ? json['ubicacion_id'] : int.parse(json['ubicacion_id']?.toString() ?? '0'),
      estado: json['estado']?.toString() ?? 'Libre',
      cultivoActual: json['cultivo_actual']?.toString() ?? 'Nada plantado',
      notas: json['notas']?.toString() ?? '',
      ancho: anchoM,
      largo: largoM,
      area: calculatedArea,
      tipoSuelo: json['tipo_suelo']?.toString(),
      sistemaRiego: json['sistema_riego']?.toString(),
      ciclos: json['ciclos'] != null
          ? (json['ciclos'] as List).map((i) => Ciclo.fromJson(i)).toList()
          : [],
    );
  }

  static double? _toDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}
