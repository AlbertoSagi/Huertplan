class Ciclo {
  final int id;
  final int cultivoId;
  final int bancalId;
  final DateTime fechaSiembra;
  final String estado;
  final String? notas;
  final int? numPlantas;
  final String? temporada;
  final DateTime? fechaFin;
  final CultivoRelation? cultivo;

  Ciclo({
    required this.id,
    required this.cultivoId,
    required this.bancalId,
    required this.fechaSiembra,
    required this.estado,
    this.notas,
    this.numPlantas,
    this.temporada,
    this.fechaFin,
    this.cultivo,
  });

  factory Ciclo.fromJson(Map<String, dynamic> json) {
    return Ciclo(
      id: json['id'] is int ? json['id'] : int.parse(json['id']?.toString() ?? '0'),
      cultivoId: json['cultivo_id'] is int ? json['cultivo_id'] : int.parse(json['cultivo_id']?.toString() ?? '0'),
      bancalId: json['bancal_id'] is int ? json['bancal_id'] : int.parse(json['bancal_id']?.toString() ?? '0'),
      fechaSiembra: DateTime.tryParse(json['fecha_siembra']?.toString() ?? '') ?? DateTime.now(),
      estado: json['estado']?.toString() ?? 'pendiente',
      notas: json['notas']?.toString(),
      numPlantas: json['num_plantas'] is int ? json['num_plantas'] : int.tryParse(json['num_plantas']?.toString() ?? ''),
      temporada: json['temporada']?.toString(),
      fechaFin: json['fecha_fin'] != null ? DateTime.tryParse(json['fecha_fin'].toString()) : null,
      cultivo: json['cultivos'] != null 
          ? CultivoRelation.fromJson(json['cultivos'] as Map<String, dynamic>) 
          : null,
    );
  }
}

// Relación parcial usada en los joins
class CultivoRelation {
  final String nombre;
  final String? imagenUrl;
  final int? marcoPlantaCm;
  final int? marcoFilaCm;
  final int? diasCosechaAprox;
  final int? recoleccionMeses;

  CultivoRelation({
    required this.nombre, 
    this.imagenUrl,
    this.marcoPlantaCm,
    this.marcoFilaCm,
    this.diasCosechaAprox,
    this.recoleccionMeses,
  });

  factory CultivoRelation.fromJson(Map<String, dynamic> json) {
    return CultivoRelation(
      nombre: json['nombre']?.toString() ?? 'Cultivo',
      imagenUrl: json['imagen_url']?.toString(),
      marcoPlantaCm: _toInt(json['marco_planta_cm']),
      marcoFilaCm: _toInt(json['marco_fila_cm']),
      diasCosechaAprox: _toInt(json['dias_cosecha_aprox']),
      recoleccionMeses: _toInt(json['recoleccion_meses']),
    );
  }

  static int? _toInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? double.tryParse(value)?.toInt();
    return null;
  }
}
