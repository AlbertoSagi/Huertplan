import 'bancal.dart';

class Ubicacion {
  final int id;
  final String nombre;
  final String? descripcion;
  final String? zonaClimatica;
  final double? latitud;
  final double? longitud;
  final List<Bancal> bancales;

  Ubicacion({
    required this.id,
    required this.nombre,
    this.descripcion,
    this.zonaClimatica,
    this.latitud,
    this.longitud,
    this.bancales = const [],
  });

  int get bancalesCount => bancales.length;
  
  int get occupiedCount => bancales.where((b) => b.ciclos.any((c) => c.estado == 'Activo')).length;

  int get libresCount => bancalesCount - occupiedCount;

  factory Ubicacion.fromJson(Map<String, dynamic> json) {
    List<Bancal> bancalesList = [];
    
    try {
      if (json['bancales'] != null && json['bancales'] is List) {
        bancalesList = (json['bancales'] as List)
            .map((b) => Bancal.fromJson(b as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      // Fallback safe parsing if needed or log error
    }

    return Ubicacion(
      id: _toInt(json['id']),
      nombre: json['nombre']?.toString() ?? 'Huerto sin nombre',
      descripcion: json['descripcion']?.toString(),
      zonaClimatica: json['zona_climatica']?.toString() ?? json['zonaClimatica']?.toString(),
      latitud: _toDouble(json['latitud']),
      longitud: _toDouble(json['longitud']),
      bancales: bancalesList,
    );
  }

  static int _toInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static double? _toDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}
