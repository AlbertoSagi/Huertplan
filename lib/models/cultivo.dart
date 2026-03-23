class Cultivo {
  final int id;
  final String nombre;
  final String? nombreCientifico;
  final String? familia;
  final String? imagenUrl;
  final List<int>? mesesSiembra;
  final List<int>? mesesSemillero;
  final List<int>? mesesCosecha;
  final int? diasCosechaAprox;
  final int? marcoPlantaCm;
  final int? marcoFilaCm;
  final int? margenBordeCm;

  final String? tipo;
  final String? riego;
  final String? dificultad;

  Cultivo({
    required this.id,
    required this.nombre,
    this.nombreCientifico,
    this.familia,
    this.imagenUrl,
    this.mesesSiembra,
    this.mesesSemillero,
    this.mesesCosecha,
    this.diasCosechaAprox,
    this.marcoPlantaCm,
    this.marcoFilaCm,
    this.margenBordeCm,
    this.tipo,
    this.riego,
    this.dificultad,
  });

  factory Cultivo.fromJson(Map<String, dynamic> json) {
    List<int>? parseMonths(dynamic value) {
      return (value as List?)
          ?.map((e) => e is int ? e : int.tryParse(e.toString()))
          .whereType<int>()
          .toList();
    }

    return Cultivo(
      id: json['id'] is int ? json['id'] : int.parse(json['id']?.toString() ?? '0'),
      nombre: json['nombre']?.toString() ?? 'Cultivo sin nombre',
      nombreCientifico: json['nombre_cientifico']?.toString(),
      familia: json['familia']?.toString(),
      imagenUrl: json['imagen_url']?.toString(),
      mesesSiembra: parseMonths(json['meses_siembra']),
      mesesSemillero: parseMonths(json['meses_semillero']),
      mesesCosecha: parseMonths(json['meses_cosecha']),
      diasCosechaAprox: json['dias_cosecha_aprox'] is int
          ? json['dias_cosecha_aprox']
          : int.tryParse(json['dias_cosecha_aprox']?.toString() ?? ''),
      marcoPlantaCm: _toInt(json['marco_planta_cm']),
      marcoFilaCm: _toInt(json['marco_fila_cm']),
      margenBordeCm: _toInt(json['margen_borde_cm']),
      tipo: json['tipo']?.toString(),
      riego: json['riego']?.toString(),
      dificultad: json['dificultad']?.toString(),
    );
  }

  static int? _toInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? double.tryParse(value)?.toInt();
    return null;
  }

  String get localAssetPath {
    if (imagenUrl != null && !imagenUrl!.startsWith('http')) {
      if (imagenUrl!.contains('.')) {
        return 'assets/images/cultivos/$imagenUrl';
      }
      return 'assets/images/cultivos/${_normalizeAssetBaseName(imagenUrl!)}.png';
    }
    return 'assets/images/cultivos/${_normalizeAssetBaseName(nombre)}.png';
  }

  String _normalizeAssetBaseName(String raw) {
    final input = raw.trim().toLowerCase();
    if (input.isEmpty) return 'cultivo';

    final noAccents = input
        .replaceAll('\u00E1', 'a')
        .replaceAll('\u00E9', 'e')
        .replaceAll('\u00ED', 'i')
        .replaceAll('\u00F3', 'o')
        .replaceAll('\u00FA', 'u')
        .replaceAll('\u00FC', 'u')
        .replaceAll('\u00F1', 'n')
        .replaceAll('\u00E7', 'c');

    if (noAccents.contains('col') && noAccents.contains('repollo')) return 'col';

    if (noAccents == 'arandano') return 'arandano';
    if (noAccents == 'calabacin') return 'calabacin';
    if (noAccents == 'calcot') return 'calcot';
    if (noAccents == 'rabano') return 'rabano';
    if (noAccents == 'rucula') return 'rucula';

    final normalized = noAccents
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');

    return normalized.isEmpty ? 'cultivo' : normalized;
  }
}
