import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../core/supabase_client_config.dart';

class ProduccionActivaPanel extends StatefulWidget {
  const ProduccionActivaPanel({super.key});

  @override
  State<ProduccionActivaPanel> createState() => _ProduccionActivaPanelState();
}

class _ProduccionActivaPanelState extends State<ProduccionActivaPanel> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _produccionPorCultivo = [];

  @override
  void initState() {
    super.initState();
    _fetchProduccionActual();
  }

  Future<void> _fetchProduccionActual() async {
    try {
      final response = await SupabaseClientConfig.client
          .from('cosechas')
          .select('*, ciclo:ciclo_id(*, cultivo:cultivo_id(id, nombre))');

      final result = _aggregateFromJoinedRows(response as List<dynamic>);
      if (!mounted) return;
      setState(() {
        _produccionPorCultivo = result;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error fetch produccion actual (join): $e');
      await _fetchProduccionFallback();
    }
  }

  Future<void> _fetchProduccionFallback() async {
    try {
      final ciclosRaw = await SupabaseClientConfig.client
          .from('ciclos')
          .select('id, estado, cultivo_id')
          .eq('estado', 'Activo');

      final ciclos = (ciclosRaw as List).whereType<Map<String, dynamic>>().toList();
      if (ciclos.isEmpty) {
        if (!mounted) return;
        setState(() {
          _produccionPorCultivo = [];
          _isLoading = false;
        });
        return;
      }

      final cicloIds = ciclos.map((c) => c['id']).where((v) => v != null).toList();
      final cultivoIds = ciclos.map((c) => c['cultivo_id']).where((v) => v != null).toSet().toList();

      final cosechasRaw = await SupabaseClientConfig.client
          .from('cosechas')
          .select('ciclo_id, peso_kg')
          .inFilter('ciclo_id', cicloIds);

      final cultivosRaw = await SupabaseClientConfig.client
          .from('cultivos')
          .select('id, nombre')
          .inFilter('id', cultivoIds);

      final Map<int, int> cultivoByCiclo = {};
      for (final c in ciclos) {
        final cicloId = c['id'];
        final cultivoId = c['cultivo_id'];
        if (cicloId is int && cultivoId is int) {
          cultivoByCiclo[cicloId] = cultivoId;
        }
      }

      final Map<int, String> nombreByCultivo = {};
      for (final c in (cultivosRaw as List).whereType<Map<String, dynamic>>()) {
        final id = c['id'];
        if (id is int) {
          nombreByCultivo[id] = c['nombre']?.toString() ?? 'Cultivo';
        }
      }

      final Map<int, Map<String, dynamic>> agrupado = {};
      for (final item in (cosechasRaw as List).whereType<Map<String, dynamic>>()) {
        final cicloId = item['ciclo_id'];
        if (cicloId is! int) continue;
        final cultivoId = cultivoByCiclo[cicloId];
        if (cultivoId == null) continue;

        final peso = (item['peso_kg'] is num) ? (item['peso_kg'] as num).toDouble() : 0.0;
        if (agrupado.containsKey(cultivoId)) {
          agrupado[cultivoId]!['total'] += peso;
        } else {
          agrupado[cultivoId] = {
            'nombre': nombreByCultivo[cultivoId] ?? 'Cultivo',
            'total': peso,
            'imagen_url': null,
          };
        }
      }

      if (!mounted) return;
      setState(() {
        _produccionPorCultivo = agrupado.values.toList();
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error fetch produccion actual (fallback): $e');
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  List<Map<String, dynamic>> _aggregateFromJoinedRows(List<dynamic> rawData) {
    final Map<int, Map<String, dynamic>> agrupado = {};
    for (final item in rawData) {
      if (item is! Map<String, dynamic>) continue;

      final ciclo = item['ciclo'];
      if (ciclo is! Map<String, dynamic> || ciclo['estado'] != 'Activo') continue;

      final cultivo = ciclo['cultivo'];
      if (cultivo is! Map<String, dynamic>) continue;

      final rawId = cultivo['id'];
      final cultivoId = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
      if (cultivoId == null) continue;

      final nombre = cultivo['nombre']?.toString() ?? 'Cultivo';
      final peso = (item['peso_kg'] is num) ? (item['peso_kg'] as num).toDouble() : 0.0;

      if (agrupado.containsKey(cultivoId)) {
        agrupado[cultivoId]!['total'] += peso;
      } else {
        agrupado[cultivoId] = {
          'nombre': nombre,
          'total': peso,
          'imagen_url': null,
        };
      }
    }
    return agrupado.values.toList();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Center(child: CircularProgressIndicator(color: Color(0xFF00E676))),
      );
    }

    if (_produccionPorCultivo.isEmpty) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 24),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF0A1F17),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
        ),
        child: Column(
          children: [
            Icon(LucideIcons.barChart2, color: Colors.white10, size: 32),
            const SizedBox(height: 12),
            const Text(
              'Sin recolecciones registradas',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white38, fontSize: 13),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      height: 110,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        scrollDirection: Axis.horizontal,
        itemCount: _produccionPorCultivo.length,
        itemBuilder: (context, index) {
          final item = _produccionPorCultivo[index];
          return _buildProduccionCard(item['nombre'], item['total'], item['imagen_url']);
        },
      ),
    );
  }

  Widget _buildProduccionCard(String nombre, double total, String? imageUrl) {
    final imagePath = _resolveCultivoAssetPath(imageUrl, nombre);

    return Container(
      width: 120,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF0A1F17),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: const Color(0xFF00E676).withOpacity(0.05),
                  borderRadius: BorderRadius.circular(4),
                ),
                clipBehavior: Clip.antiAlias,
                child: imageUrl != null && imageUrl.startsWith('http')
                    ? Image.network(
                        imageUrl,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) =>
                            const Icon(LucideIcons.sprout, color: Color(0xFF00E676), size: 12),
                      )
                    : Image.asset(
                        imagePath,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) =>
                            const Icon(LucideIcons.sprout, color: Color(0xFF00E676), size: 12),
                      ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  nombre,
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            total.toStringAsFixed(1),
            style: const TextStyle(
              color: Color(0xFF00E676),
              fontSize: 18,
              fontWeight: FontWeight.bold,
              height: 1.0,
            ),
          ),
          const Text(
            'kg cosechados',
            style: TextStyle(color: Colors.white38, fontSize: 9, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  String _resolveCultivoAssetPath(String? imageRef, String cultivoNombre) {
    if (imageRef != null && imageRef.isNotEmpty && !imageRef.startsWith('http')) {
      if (imageRef.contains('/')) return imageRef;
      if (imageRef.contains('.')) return 'assets/images/cultivos/$imageRef';
      return 'assets/images/cultivos/${_normalizeCultivoAssetBase(imageRef)}.png';
    }
    return 'assets/images/cultivos/${_normalizeCultivoAssetBase(cultivoNombre)}.png';
  }

  String _normalizeCultivoAssetBase(String raw) {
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
