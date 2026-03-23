class Cosecha {
  final int id;
  final int cicloId;
  final double pesoKg;
  final int unidades;
  final DateTime fechaCosecha;
  final String? observaciones;

  Cosecha({
    required this.id,
    required this.cicloId,
    required this.pesoKg,
    required this.unidades,
    required this.fechaCosecha,
    this.observaciones,
  });

  factory Cosecha.fromJson(Map<String, dynamic> json) {
    return Cosecha(
      id: json['id'] is int ? json['id'] : int.parse(json['id']?.toString() ?? '0'),
      cicloId: json['ciclo_id'] is int ? json['ciclo_id'] : int.parse(json['ciclo_id']?.toString() ?? '0'),
      pesoKg: (json['peso_kg'] is num) ? (json['peso_kg'] as num).toDouble() : double.parse(json['peso_kg']?.toString() ?? '0.0'),
      unidades: json['unidades'] is int ? json['unidades'] : int.parse(json['unidades']?.toString() ?? '0'),
      fechaCosecha: DateTime.tryParse(json['fecha_cosecha']?.toString() ?? '') ?? DateTime.now(),
      observaciones: json['observaciones']?.toString(),
    );
  }
}
