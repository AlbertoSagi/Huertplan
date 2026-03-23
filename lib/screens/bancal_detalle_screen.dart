import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../core/supabase_client_config.dart';
import '../models/bancal.dart';
import '../models/ciclo.dart';
import '../models/cultivo.dart';

enum _CloseCycleChoice { cancel, closeOnly, harvestAndClose }

class BancalDetalleScreen extends StatefulWidget {
  final Bancal bancal;

  const BancalDetalleScreen({super.key, required this.bancal});

  @override
  State<BancalDetalleScreen> createState() => _BancalDetalleScreenState();
}

class _BancalDetalleScreenState extends State<BancalDetalleScreen> {
  static const List<String> _tiposSuelo = <String>[
    'Franco',
    'Arenoso',
    'Arcilloso',
    'Franco-Arenoso',
    'Franco-Arcilloso',
    'Ácido',
  ];

  static const List<String> _sistemasRiego = <String>[
    'Goteo',
    'Aspersión',
    'Manual',
    'Exudación',
  ];

  late Bancal _bancal;
  List<Cultivo> _cultivos = [];
  List<String> _temporadasEnum = <String>['Primavera', 'Verano', 'Invierno'];
  Map<int, Map<String, dynamic>> _latestHarvestByCycle = {};
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _bancal = widget.bancal;
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    await _reloadBancal();
    await _fetchCultivos();
    await _fetchTemporadasEnum();
  }

  Future<void> _reloadBancal() async {
    try {
      final data = await SupabaseClientConfig.client
          .from('bancales')
          .select('*, ciclos(*, cultivos(*))')
          .eq('id', _bancal.id)
          .single();
      if (!mounted) return;
      setState(() {
        _bancal = Bancal.fromJson(Map<String, dynamic>.from(data));
      });
      await _reloadLatestHarvests();
    } catch (e) {
      debugPrint('Error recargando bancal ${_bancal.id}: $e');
    }
  }

  Future<void> _reloadLatestHarvests() async {
    try {
      final activeIds = _bancal.ciclos.where((c) => c.estado == 'Activo').map((c) => c.id).toList();
      if (activeIds.isEmpty) {
        if (!mounted) return;
        setState(() => _latestHarvestByCycle = {});
        return;
      }

      final data = await SupabaseClientConfig.client
          .from('cosechas')
          .select('ciclo_id, fecha_cosecha, peso_kg')
          .inFilter('ciclo_id', activeIds)
          .order('fecha_cosecha', ascending: false);

      final Map<int, Map<String, dynamic>> latest = {};
      for (final row in (data as List).whereType<Map<String, dynamic>>()) {
        final cycleId = row['ciclo_id'];
        if (cycleId is! int) continue;
        latest.putIfAbsent(cycleId, () => row);
      }

      if (!mounted) return;
      setState(() => _latestHarvestByCycle = latest);
    } catch (e) {
      debugPrint('Error cargando ultima cosecha por ciclo: $e');
    }
  }

  Future<void> _fetchCultivos() async {
    try {
      final data = await SupabaseClientConfig.client
          .from('cultivos')
          .select()
          .order('nombre');
      if (!mounted) return;
      setState(() {
        _cultivos = (data as List).map((e) => Cultivo.fromJson(Map<String, dynamic>.from(e))).toList();
      });
    } catch (e) {
      debugPrint('Error cargando cultivos: $e');
    }
  }

  Future<void> _fetchTemporadasEnum() async {
    try {
      final data = await SupabaseClientConfig.client
          .from('ciclos')
          .select('temporada');
      final values = (data as List)
          .whereType<Map<String, dynamic>>()
          .map((e) => e['temporada']?.toString())
          .whereType<String>()
          .where((s) => s.trim().isNotEmpty)
          .toSet()
          .toList()
        ..sort();
      if (values.isEmpty) return;
      if (!mounted) return;
      setState(() => _temporadasEnum = values);
    } catch (e) {
      debugPrint('Error cargando enum temporada: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeCycles = _sortedActiveCycles(_bancal.ciclos.where((c) => c.estado == 'Activo').toList());
    final closedCycles = _sortedByDateDesc(_bancal.ciclos.where((c) => c.estado == 'Cerrado').toList());
    final occupancyPct = _calculateOccupancyPct(_bancal);
    final statusColor = _statusColor(occupancyPct);

    return Scaffold(
      backgroundColor: const Color(0xFF010C08),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text('Gestion de Bancal', style: TextStyle(color: Colors.white, fontSize: 16)),
        actions: [
          PopupMenuButton<String>(
            color: const Color(0xFF0A1F17),
            icon: const Icon(LucideIcons.moreVertical, color: Colors.white70),
            onSelected: (value) {
              if (value == 'edit') _showEditDialog();
              if (value == 'delete') _confirmDelete();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Editar bancal', style: TextStyle(color: Colors.white))),
              PopupMenuItem(value: 'delete', child: Text('Eliminar bancal', style: TextStyle(color: Color(0xFFFF5252)))),
            ],
          ),
        ],
      ),
      body: _isSaving
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF00E676)))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        _bancal.nombre.toUpperCase(),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 28, letterSpacing: 0.6),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _topPill(
                          icon: LucideIcons.percent,
                          label: occupancyPct <= 0 ? 'LIBRE' : '${occupancyPct.toStringAsFixed(0)}% OCUPADO',
                          color: statusColor,
                        ),
                        const SizedBox(width: 6),
                        _topPill(
                          icon: LucideIcons.leaf,
                          label: '${activeCycles.length} ciclos activos',
                          color: const Color(0xFF00E676),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _compactMetricCard(
                        icon: LucideIcons.maximize,
                        label: 'Dimensiones',
                        value: '${_bancal.largo.toStringAsFixed(1)}m x ${_bancal.ancho.toStringAsFixed(1)}m',
                        topRight: '${_bancal.area.toStringAsFixed(1)} m2',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _compactMetricCard(
                        icon: LucideIcons.droplets,
                        label: 'Sistema de riego',
                        value: _bancal.sistemaRiego ?? 'No definido',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _compactMetricCard(
                        icon: LucideIcons.layers,
                        label: 'Tipo de tierra',
                        value: _bancal.tipoSuelo ?? 'No definido',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _layoutPreview(activeCycles, statusColor),
                const SizedBox(height: 14),
                _cyclesSection(activeCycles, closedCycles),
              ],
            ),
    );
  }

  Widget _topPill({required IconData icon, required String label, required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _compactMetricCard({
    required IconData icon,
    required String label,
    required String value,
    String? topRight,
  }) {
    return SizedBox(
      height: 78,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFF0A1F17),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withOpacity(0.06)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 12, color: const Color(0xFF00E676)),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(color: Colors.white54, fontSize: 9),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (topRight != null)
                  Text(
                    topRight,
                    style: const TextStyle(color: Colors.white70, fontSize: 8, fontWeight: FontWeight.w700),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _layoutPreview(List<Ciclo> activeCycles, Color statusColor) {
    final totalArea = _bancal.area > 0 ? _bancal.area : 5.0;
    final usedByCycle = activeCycles.map((c) => MapEntry(c, _cycleUsedArea(c))).toList();
    final usedArea = usedByCycle.fold<double>(0, (sum, item) => sum + item.value);
    final freeArea = (totalArea - usedArea).clamp(0, totalArea);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF0A1F17),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Visual del Bancal', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          if (activeCycles.isEmpty)
            Container(
              height: 78,
              decoration: BoxDecoration(
                color: const Color(0xFF00E676).withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF00E676).withOpacity(0.3)),
              ),
              alignment: Alignment.center,
              child: const Text('BANCAL LIBRE', style: TextStyle(color: Color(0xFF00E676), fontWeight: FontWeight.w700)),
            )
          else
            SizedBox(
              height: 78,
              child: Row(
                children: [
                  ...usedByCycle.map((entry) {
                    final cycle = entry.key;
                    final area = entry.value <= 0 ? 0.1 : entry.value;
                    final ratio = (area / totalArea).clamp(0.05, 1.0);
                    return Expanded(
                      flex: (ratio * 1000).round(),
                      child: Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: _layoutSegment(cycle, statusColor),
                      ),
                    );
                  }),
                  if (freeArea > 0.01)
                    Expanded(
                      flex: ((freeArea / totalArea) * 1000).round(),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.04),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white.withOpacity(0.1)),
                        ),
                        alignment: Alignment.center,
                        child: const Text('LIBRE', style: TextStyle(color: Colors.white54, fontSize: 10, fontWeight: FontWeight.w700)),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _layoutSegment(Ciclo cycle, Color statusColor) {
    final name = cycle.cultivo?.nombre ?? 'Cultivo';
    return Container(
      decoration: BoxDecoration(
        color: statusColor.withOpacity(0.15),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: statusColor.withOpacity(0.32)),
      ),
      padding: const EdgeInsets.all(6),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _cycleAvatar(cycle, size: 22),
          const SizedBox(height: 4),
          Text(
            name.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _cycleAvatar(Ciclo cycle, {double size = 28}) {
    final imageRef = cycle.cultivo?.imagenUrl;
    final fallbackName = cycle.cultivo?.nombre ?? 'cultivo';
    final imagePath = _resolveCultivoAssetPath(imageRef, fallbackName);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF0A1F17),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withOpacity(0.15)),
      ),
      clipBehavior: Clip.antiAlias,
      child: imageRef != null && imageRef.startsWith('http')
          ? Image.network(
              imageRef,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const Icon(LucideIcons.leaf, size: 14, color: Colors.white54),
            )
          : Image.asset(
              imagePath,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const Icon(LucideIcons.leaf, size: 14, color: Colors.white54),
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
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('ñ', 'n')
        .replaceAll('ç', 'c');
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

  Widget _cyclesSection(List<Ciclo> activeCycles, List<Ciclo> closedCycles) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF0A1F17),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Ciclos (${activeCycles.length} activos, ${closedCycles.length} cerrados)',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                ),
              ),
              TextButton.icon(
                onPressed: _cultivos.isEmpty ? null : _showCreateCycleDialog,
                icon: const Icon(LucideIcons.plus, size: 14),
                label: const Text('Añadir'),
                style: TextButton.styleFrom(foregroundColor: const Color(0xFF00E676)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (activeCycles.isEmpty)
            const Text('No hay ciclos activos.', style: TextStyle(color: Colors.white54))
          else
            ...activeCycles.map((c) => _cycleRow(c, isClosed: false)),
          if (closedCycles.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('Histórico', style: TextStyle(color: Colors.white54, fontWeight: FontWeight.w700, fontSize: 12)),
            const SizedBox(height: 8),
            ...closedCycles.take(6).map((c) => _cycleRow(c, isClosed: true)),
          ],
        ],
      ),
    );
  }

  Widget _cycleRow(Ciclo cycle, {required bool isClosed}) {
    final eta = _estimatedFirstHarvest(cycle);
    final latestHarvest = _latestHarvestByCycle[cycle.id];

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isClosed ? Colors.white.withOpacity(0.02) : Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Row(
        children: [
          _cycleAvatar(cycle),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(cycle.cultivo?.nombre ?? 'Cultivo', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                  'Siembra: ${cycle.fechaSiembra.day}/${cycle.fechaSiembra.month}/${cycle.fechaSiembra.year}',
                  style: const TextStyle(color: Colors.white54, fontSize: 11),
                ),
                const SizedBox(height: 2),
                if (!isClosed && latestHarvest != null)
                  Text(
                    _latestHarvestLabel(latestHarvest),
                    style: const TextStyle(color: Colors.white54, fontSize: 11),
                  )
                else
                  Text(
                    eta == null
                        ? 'Primera cosecha estimada: sin dato'
                        : 'Primera cosecha estimada: ${eta.day}/${eta.month}/${eta.year}',
                    style: const TextStyle(color: Colors.white54, fontSize: 11),
                  ),
                if (isClosed && cycle.fechaFin != null)
                  Text(
                    'Cerrado: ${cycle.fechaFin!.day}/${cycle.fechaFin!.month}/${cycle.fechaFin!.year}',
                    style: const TextStyle(color: Colors.white38, fontSize: 11),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.08),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              isClosed ? 'Cerrado' : (cycle.temporada ?? 'En curso'),
              style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            onPressed: () => _showCycleActionsDialog(cycle),
            icon: const Icon(LucideIcons.moreVertical, color: Colors.white54, size: 16),
            constraints: const BoxConstraints(minHeight: 24, minWidth: 24),
            padding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }

  String _latestHarvestLabel(Map<String, dynamic> row) {
    final fecha = DateTime.tryParse(row['fecha_cosecha']?.toString() ?? '');
    final peso = (row['peso_kg'] is num) ? (row['peso_kg'] as num).toDouble() : 0.0;
    if (fecha == null) return 'Última cosecha: ${peso.toStringAsFixed(1)} kg';
    return 'Última cosecha: ${peso.toStringAsFixed(1)} kg (${fecha.day}/${fecha.month}/${fecha.year})';
  }

  double _calculateOccupancyPct(Bancal bancal) {
    double totalUsedArea = 0;
    final activeCycles = bancal.ciclos.where((c) => c.estado == 'Activo').toList();
    for (final cycle in activeCycles) {
      if (cycle.numPlantas != null && cycle.cultivo != null) {
        final mp = (cycle.cultivo!.marcoPlantaCm ?? 30).toDouble();
        final mf = (cycle.cultivo!.marcoFilaCm ?? 30).toDouble();
        totalUsedArea += cycle.numPlantas! * (mp * mf / 10000.0);
      }
    }
    final totalArea = bancal.area > 0 ? bancal.area : 5.0;
    final pct = (totalUsedArea / totalArea) * 100;
    return pct > 100 ? 100 : pct;
  }

  List<Ciclo> _sortedActiveCycles(List<Ciclo> cycles) {
    final sorted = [...cycles];
    sorted.sort((a, b) {
      final pa = a.numPlantas ?? 0;
      final pb = b.numPlantas ?? 0;
      return pb.compareTo(pa);
    });
    return sorted;
  }

  List<Ciclo> _sortedByDateDesc(List<Ciclo> cycles) {
    final sorted = [...cycles];
    sorted.sort((a, b) {
      final da = a.fechaFin ?? a.fechaSiembra;
      final db = b.fechaFin ?? b.fechaSiembra;
      return db.compareTo(da);
    });
    return sorted;
  }

  Future<void> _showCreateCycleDialog() async {
    if (_cultivos.isEmpty) return;
    final formKey = GlobalKey<FormState>();
    Cultivo? selectedCultivo = _cultivos.first;
    String selectedTemporada = _temporadasEnum.first;
    DateTime fechaSiembra = DateTime.now();
    final numPlantasController = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF0A1F17),
          title: const Text('Nuevo ciclo', style: TextStyle(color: Colors.white)),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<int>(
                    value: selectedCultivo?.id,
                    items: _cultivos
                        .map((c) => DropdownMenuItem<int>(value: c.id, child: Text(c.nombre)))
                        .toList(),
                    onChanged: (id) => setDialogState(() {
                      selectedCultivo = _cultivos.firstWhere((c) => c.id == id);
                    }),
                    validator: (v) => v == null ? 'Selecciona un cultivo' : null,
                    dropdownColor: const Color(0xFF0A1F17),
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Cultivo',
                      labelStyle: TextStyle(color: Colors.white54),
                    ),
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: fechaSiembra,
                        firstDate: DateTime(2020, 1, 1),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) {
                        setDialogState(() => fechaSiembra = picked);
                      }
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Fecha de siembra',
                        labelStyle: TextStyle(color: Colors.white54),
                      ),
                      child: Text(
                        '${fechaSiembra.day}/${fechaSiembra.month}/${fechaSiembra.year}',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _input(numPlantasController, 'Nº plantas (opcional)', number: true),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: selectedTemporada,
                    items: _temporadasEnum
                        .map((t) => DropdownMenuItem<String>(value: t, child: Text(t)))
                        .toList(),
                    onChanged: (v) => setDialogState(() => selectedTemporada = v ?? selectedTemporada),
                    validator: (v) => v == null || v.isEmpty ? 'Selecciona una temporada' : null,
                    dropdownColor: const Color(0xFF0A1F17),
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Temporada',
                      labelStyle: TextStyle(color: Colors.white54),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar', style: TextStyle(color: Colors.white54)),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final rawPlants = numPlantasController.text.trim();
                if (rawPlants.isNotEmpty && int.tryParse(rawPlants) == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Nº plantas debe ser un entero.'), backgroundColor: Colors.orangeAccent),
                  );
                  return;
                }
                Navigator.pop(context);
                await _createCycle(
                  cultivoId: selectedCultivo!.id,
                  fechaSiembra: fechaSiembra,
                  numPlantas: rawPlants.isEmpty ? null : int.parse(rawPlants),
                  temporada: selectedTemporada,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00E676),
                foregroundColor: const Color(0xFF010C08),
              ),
              child: const Text('Crear'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCycleActionsDialog(Ciclo cycle) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF0A1F17),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(LucideIcons.pencil, color: Colors.white70),
              title: const Text('Editar ciclo', style: TextStyle(color: Colors.white)),
              onTap: () async {
                Navigator.pop(context);
                await _showEditCycleDialog(cycle);
              },
            ),
            if (cycle.estado == 'Activo')
              ListTile(
                leading: const Icon(LucideIcons.checkCircle2, color: Color(0xFF00E676)),
                title: const Text('Cerrar ciclo', style: TextStyle(color: Colors.white)),
                onTap: () async {
                  Navigator.pop(context);
                  await _closeCycle(cycle);
                },
              )
            else
              ListTile(
                leading: const Icon(LucideIcons.rotateCcw, color: Color(0xFF00E676)),
                title: const Text('Reabrir ciclo', style: TextStyle(color: Colors.white)),
                onTap: () async {
                  Navigator.pop(context);
                  await _reopenCycle(cycle);
                },
              ),
            ListTile(
              leading: const Icon(LucideIcons.trash2, color: Color(0xFFFF5252)),
              title: const Text('Eliminar ciclo', style: TextStyle(color: Color(0xFFFF5252))),
              onTap: () async {
                Navigator.pop(context);
                await _deleteCycle(cycle);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showEditCycleDialog(Ciclo cycle) async {
    final formKey = GlobalKey<FormState>();
    DateTime fechaSiembra = cycle.fechaSiembra;
    final numPlantasController = TextEditingController(text: cycle.numPlantas?.toString() ?? '');
    String selectedTemporada = _temporadasEnum.contains(cycle.temporada) ? cycle.temporada! : _temporadasEnum.first;

    await showDialog<void>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF0A1F17),
          title: const Text('Editar ciclo', style: TextStyle(color: Colors.white)),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: fechaSiembra,
                        firstDate: DateTime(2020, 1, 1),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) setDialogState(() => fechaSiembra = picked);
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Fecha de siembra',
                        labelStyle: TextStyle(color: Colors.white54),
                      ),
                      child: Text(
                        '${fechaSiembra.day}/${fechaSiembra.month}/${fechaSiembra.year}',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _input(numPlantasController, 'Nº plantas (opcional)', number: true),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: selectedTemporada,
                    items: _temporadasEnum
                        .map((t) => DropdownMenuItem<String>(value: t, child: Text(t)))
                        .toList(),
                    onChanged: (v) => setDialogState(() => selectedTemporada = v ?? selectedTemporada),
                    validator: (v) => v == null || v.isEmpty ? 'Selecciona una temporada' : null,
                    dropdownColor: const Color(0xFF0A1F17),
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Temporada',
                      labelStyle: TextStyle(color: Colors.white54),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar', style: TextStyle(color: Colors.white54)),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final rawPlants = numPlantasController.text.trim();
                if (rawPlants.isNotEmpty && int.tryParse(rawPlants) == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Nº plantas debe ser un entero.'), backgroundColor: Colors.orangeAccent),
                  );
                  return;
                }
                Navigator.pop(context);
                await _updateCycle(
                  cycleId: cycle.id,
                  fechaSiembra: fechaSiembra,
                  numPlantas: rawPlants.isEmpty ? null : int.parse(rawPlants),
                  temporada: selectedTemporada,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00E676),
                foregroundColor: const Color(0xFF010C08),
              ),
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _createCycle({
    required int cultivoId,
    required DateTime fechaSiembra,
    required int? numPlantas,
    required String temporada,
  }) async {
    final selectedCultivo = _findCultivoById(cultivoId);
    if (selectedCultivo == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cultivo no encontrado.'), backgroundColor: Colors.orangeAccent),
      );
      return;
    }
    if (!_validateCycleCapacity(cultivo: selectedCultivo, numPlantas: numPlantas, excludingCycleId: null)) {
      return;
    }

    setState(() => _isSaving = true);
    try {
      await SupabaseClientConfig.client.from('ciclos').insert({
        'bancal_id': _bancal.id,
        'cultivo_id': cultivoId,
        'fecha_siembra': fechaSiembra.toIso8601String(),
        'estado': 'Activo',
        'num_plantas': numPlantas,
        'temporada': temporada,
      });
      await _reloadBancal();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ciclo creado'), backgroundColor: Color(0xFF00E676)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error creando ciclo: $e'), backgroundColor: Colors.redAccent),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _updateCycle({
    required int cycleId,
    required DateTime fechaSiembra,
    required int? numPlantas,
    required String temporada,
  }) async {
    final cycle = _findCycleById(cycleId);
    if (cycle == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ciclo no encontrado.'), backgroundColor: Colors.orangeAccent),
      );
      return;
    }
    final cultivo = _resolveCultivoForCycle(cycle);
    if (cultivo != null && !_validateCycleCapacity(cultivo: cultivo, numPlantas: numPlantas, excludingCycleId: cycleId)) {
      return;
    }

    setState(() => _isSaving = true);
    try {
      await SupabaseClientConfig.client.from('ciclos').update({
        'fecha_siembra': fechaSiembra.toIso8601String(),
        'num_plantas': numPlantas,
        'temporada': temporada,
      }).eq('id', cycleId);
      await _reloadBancal();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ciclo actualizado'), backgroundColor: Color(0xFF00E676)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error actualizando ciclo: $e'), backgroundColor: Colors.redAccent),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _closeCycle(Ciclo cycle) async {
    final harvestCount = await _countHarvestsForCycle(cycle.id);
    if (!mounted) return;

    final closeChoice = await showDialog<_CloseCycleChoice>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF0A1F17),
        title: const Text('Cerrar ciclo', style: TextStyle(color: Colors.white)),
        content: Text(
          harvestCount > 0
              ? 'Este ciclo ya tiene $harvestCount cosecha(s). Puedes cerrar directamente o registrar cosecha final.'
              : 'Este ciclo no tiene cosechas registradas. Puedes cerrarlo con 0 cosechas o registrar una final.',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, _CloseCycleChoice.cancel),
            child: const Text('Cancelar', style: TextStyle(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, _CloseCycleChoice.closeOnly),
            child: const Text('Cerrar ciclo', style: TextStyle(color: Colors.white)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, _CloseCycleChoice.harvestAndClose),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00E676),
              foregroundColor: const Color(0xFF010C08),
            ),
            child: const Text('Cosecha final + cerrar'),
          ),
        ],
      ),
    );

    if (closeChoice == null || closeChoice == _CloseCycleChoice.cancel) return;

    if (closeChoice == _CloseCycleChoice.harvestAndClose) {
      final harvestPayload = await _showFinalHarvestDialog(cycle);
      if (harvestPayload == null) return;
      try {
        await SupabaseClientConfig.client.from('cosechas').insert(harvestPayload);
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error registrando cosecha final: $e'), backgroundColor: Colors.redAccent),
        );
        return;
      }
    }

    setState(() => _isSaving = true);
    try {
      await SupabaseClientConfig.client.from('ciclos').update({
        'estado': 'Cerrado',
        'fecha_fin': DateTime.now().toIso8601String(),
      }).eq('id', cycle.id);
      await _reloadBancal();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            closeChoice == _CloseCycleChoice.closeOnly
                ? (harvestCount > 0
                    ? 'Ciclo cerrado. Se toma como última cosecha la última registrada.'
                    : 'Ciclo cerrado con 0 cosechas registradas.')
                : 'Ciclo cerrado con cosecha final registrada.',
          ),
          backgroundColor: const Color(0xFF00E676),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error cerrando ciclo: $e'), backgroundColor: Colors.redAccent),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _reopenCycle(Ciclo cycle) async {
    final cultivo = _resolveCultivoForCycle(cycle);
    if (cultivo != null &&
        !_validateCycleCapacity(cultivo: cultivo, numPlantas: cycle.numPlantas, excludingCycleId: cycle.id)) {
      return;
    }

    setState(() => _isSaving = true);
    try {
      await SupabaseClientConfig.client.from('ciclos').update({
        'estado': 'Activo',
        'fecha_fin': null,
      }).eq('id', cycle.id);
      await _reloadBancal();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ciclo reabierto'), backgroundColor: Color(0xFF00E676)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error reabriendo ciclo: $e'), backgroundColor: Colors.redAccent),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteCycle(Ciclo cycle) async {
    final harvestCount = await _countHarvestsForCycle(cycle.id);
    if (harvestCount > 0) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se puede eliminar: el ciclo tiene $harvestCount cosecha(s) asociadas.'),
          backgroundColor: Colors.orangeAccent,
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF0A1F17),
        title: const Text('Eliminar ciclo', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Se eliminará el ciclo y puede fallar si tiene cosechas asociadas.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF5252)),
            child: const Text('Eliminar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _isSaving = true);
    try {
      await SupabaseClientConfig.client.from('ciclos').delete().eq('id', cycle.id);
      await _reloadBancal();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ciclo eliminado'), backgroundColor: Color(0xFF00E676)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error eliminando ciclo: $e'), backgroundColor: Colors.redAccent),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<int> _countHarvestsForCycle(int cycleId) async {
    try {
      final rows = await SupabaseClientConfig.client
          .from('cosechas')
          .select('id')
          .eq('ciclo_id', cycleId);
      return (rows as List).length;
    } catch (_) {
      return 0;
    }
  }

  Future<Map<String, dynamic>?> _showFinalHarvestDialog(Ciclo cycle) async {
    final formKey = GlobalKey<FormState>();
    final pesoController = TextEditingController();
    final unidadesController = TextEditingController();
    final obsController = TextEditingController();
    DateTime fecha = DateTime.now();

    return await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF0A1F17),
          title: const Text('Cosecha final', style: TextStyle(color: Colors.white)),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: fecha,
                        firstDate: DateTime(2020, 1, 1),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) {
                        setDialogState(() => fecha = picked);
                      }
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Fecha',
                        labelStyle: TextStyle(color: Colors.white54),
                      ),
                      child: Text(
                        '${fecha.day}/${fecha.month}/${fecha.year}',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _input(
                    pesoController,
                    'Peso (kg)',
                    number: true,
                    validator: (v) {
                      final n = double.tryParse((v ?? '').trim().replaceAll(',', '.'));
                      if (n == null || n <= 0) return 'Introduce un peso válido';
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),
                  _input(
                    unidadesController,
                    'Unidades (opcional)',
                    number: true,
                    validator: (v) {
                      final txt = (v ?? '').trim();
                      if (txt.isEmpty) return null;
                      final n = int.tryParse(txt);
                      if (n == null || n < 0) return 'Introduce un entero >= 0';
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),
                  _input(obsController, 'Observaciones (opcional)'),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, null),
              child: const Text('Cancelar', style: TextStyle(color: Colors.white54)),
            ),
            ElevatedButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                final peso = double.parse(pesoController.text.trim().replaceAll(',', '.'));
                final unidades = unidadesController.text.trim().isEmpty ? null : int.parse(unidadesController.text.trim());
                Navigator.pop(context, {
                  'ciclo_id': cycle.id,
                  'fecha_cosecha': _toIsoDate(fecha),
                  'peso_kg': peso,
                  'unidades': unidades,
                  'observaciones': obsController.text.trim().isEmpty ? null : obsController.text.trim(),
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00E676),
                foregroundColor: const Color(0xFF010C08),
              ),
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  String _toIsoDate(DateTime d) {
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }

  Cultivo? _resolveCultivoForCycle(Ciclo cycle) {
    final byId = _findCultivoById(cycle.cultivoId);
    if (byId != null) return byId;
    final rel = cycle.cultivo;
    if (rel == null) return null;
    return Cultivo(
      id: cycle.cultivoId,
      nombre: rel.nombre,
      imagenUrl: rel.imagenUrl,
      marcoPlantaCm: rel.marcoPlantaCm,
      marcoFilaCm: rel.marcoFilaCm,
      diasCosechaAprox: rel.diasCosechaAprox,
      mesesSiembra: null,
      mesesSemillero: null,
      mesesCosecha: null,
      familia: null,
      nombreCientifico: null,
      margenBordeCm: null,
      tipo: null,
      riego: null,
      dificultad: null,
    );
  }

  Cultivo? _findCultivoById(int id) {
    for (final c in _cultivos) {
      if (c.id == id) return c;
    }
    return null;
  }

  Ciclo? _findCycleById(int id) {
    for (final c in _bancal.ciclos) {
      if (c.id == id) return c;
    }
    return null;
  }

  bool _validateCycleCapacity({
    required Cultivo cultivo,
    required int? numPlantas,
    required int? excludingCycleId,
  }) {
    if (numPlantas == null || numPlantas <= 0) return true;

    final totalArea = _bancal.area > 0 ? _bancal.area : 5.0;
    final activeCycles = _bancal.ciclos.where((c) => c.estado == 'Activo' && c.id != excludingCycleId).toList();
    final currentUsed = activeCycles.fold<double>(0, (sum, c) => sum + _cycleUsedArea(c));

    final mp = (cultivo.marcoPlantaCm ?? 30).toDouble();
    final mf = (cultivo.marcoFilaCm ?? 30).toDouble();
    final newArea = numPlantas * (mp * mf / 10000.0);
    final projected = currentUsed + newArea;

    if (projected > totalArea) {
      final free = (totalArea - currentUsed).clamp(0, totalArea);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No hay espacio suficiente. Libre: ${free.toStringAsFixed(2)} m2'),
          backgroundColor: Colors.orangeAccent,
        ),
      );
      return false;
    }
    return true;
  }

  double _cycleUsedArea(Ciclo cycle) {
    if (cycle.numPlantas == null || cycle.numPlantas! <= 0 || cycle.cultivo == null) return 0;
    final mp = (cycle.cultivo!.marcoPlantaCm ?? 30).toDouble();
    final mf = (cycle.cultivo!.marcoFilaCm ?? 30).toDouble();
    return cycle.numPlantas! * (mp * mf / 10000.0);
  }

  DateTime? _estimatedFirstHarvest(Ciclo cycle) {
    final months = cycle.cultivo?.recoleccionMeses;
    if (months == null || months <= 0) return null;
    return _addMonths(cycle.fechaSiembra, months);
  }

  DateTime _addMonths(DateTime date, int months) {
    final targetMonthIndex = date.month - 1 + months;
    final year = date.year + (targetMonthIndex ~/ 12);
    final month = (targetMonthIndex % 12) + 1;
    final lastDay = DateTime(year, month + 1, 0).day;
    final day = date.day > lastDay ? lastDay : date.day;
    return DateTime(year, month, day);
  }

  Color _statusColor(double occupancyPct) {
    if (occupancyPct > 90) return const Color(0xFFFF5252);
    if (occupancyPct > 0) return const Color(0xFFFF9800);
    return const Color(0xFF00E676);
  }

  Future<void> _showEditDialog() async {
    final formKey = GlobalKey<FormState>();
    final nombreController = TextEditingController(text: _bancal.nombre);
    final anchoController = TextEditingController(text: _bancal.ancho.toString());
    final largoController = TextEditingController(text: _bancal.largo.toString());
    String? selectedRiego = _normalizeRiego(_bancal.sistemaRiego);
    String? selectedSuelo = _normalizeSuelo(_bancal.tipoSuelo);

    await showDialog<void>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF0A1F17),
          title: const Text('Editar bancal', style: TextStyle(color: Colors.white)),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _input(nombreController, 'Nombre', validator: _required),
                  const SizedBox(height: 10),
                  _input(largoController, 'Largo (m)', number: true, validator: _positiveNumber),
                  const SizedBox(height: 10),
                  _input(anchoController, 'Ancho (m)', number: true, validator: _positiveNumber),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: selectedRiego,
                    items: _sistemasRiego.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                    onChanged: (v) => setDialogState(() => selectedRiego = v),
                    validator: (v) => v == null || v.isEmpty ? 'Selecciona un sistema de riego' : null,
                    dropdownColor: const Color(0xFF0A1F17),
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Sistema de riego',
                      labelStyle: TextStyle(color: Colors.white54),
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: selectedSuelo,
                    items: _tiposSuelo.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                    onChanged: (v) => setDialogState(() => selectedSuelo = v),
                    validator: (v) => v == null || v.isEmpty ? 'Selecciona un tipo de suelo' : null,
                    dropdownColor: const Color(0xFF0A1F17),
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Tipo de suelo',
                      labelStyle: TextStyle(color: Colors.white54),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar', style: TextStyle(color: Colors.white54)),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                Navigator.pop(context);
                await _updateBancal(
                  nombre: nombreController.text.trim(),
                  largo: double.parse(largoController.text.replaceAll(',', '.')),
                  ancho: double.parse(anchoController.text.replaceAll(',', '.')),
                  riego: selectedRiego!,
                  suelo: selectedSuelo!,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00E676),
                foregroundColor: const Color(0xFF010C08),
              ),
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  String? _normalizeRiego(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    if (_sistemasRiego.contains(value)) return value;
    if (value == 'Aspersion') return 'Aspersión';
    if (value == 'Exudacion') return 'Exudación';
    return null;
  }

  String? _normalizeSuelo(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    if (_tiposSuelo.contains(value)) return value;
    if (value == 'Acido') return 'Ácido';
    return null;
  }

  TextFormField _input(
    TextEditingController controller,
    String label, {
    bool number = false,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: number ? const TextInputType.numberWithOptions(decimal: true, signed: false) : TextInputType.text,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white54),
      ),
    );
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) return 'Campo obligatorio';
    return null;
  }

  String? _positiveNumber(String? value) {
    if (value == null || value.trim().isEmpty) return 'Campo obligatorio';
    final parsed = double.tryParse(value.replaceAll(',', '.'));
    if (parsed == null || parsed <= 0) return 'Debe ser mayor que 0';
    return null;
  }

  Future<void> _updateBancal({
    required String nombre,
    required double ancho,
    required double largo,
    required String riego,
    required String suelo,
  }) async {
    setState(() => _isSaving = true);
    try {
      await SupabaseClientConfig.client.from('bancales').update({
        'nombre': nombre,
        'ancho_m': ancho,
        'largo_m': largo,
        'sistema_riego': riego,
        'tipo_suelo': suelo,
      }).eq('id', _bancal.id);

      if (!mounted) return;
      setState(() {
        _bancal = Bancal(
          id: _bancal.id,
          nombre: nombre,
          ubicacionId: _bancal.ubicacionId,
          estado: _bancal.estado,
          cultivoActual: _bancal.cultivoActual,
          notas: _bancal.notas,
          ancho: ancho,
          largo: largo,
          area: ancho * largo,
          tipoSuelo: suelo,
          sistemaRiego: riego,
          ciclos: _bancal.ciclos,
        );
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bancal actualizado'), backgroundColor: Color(0xFF00E676)),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error actualizando bancal: $e'), backgroundColor: Colors.redAccent),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _confirmDelete() async {
    await showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF0A1F17),
        title: const Text('Eliminar bancal', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Se eliminara este bancal. Si tiene ciclos asociados, la base puede impedirlo.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _deleteBancal();
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF5252), foregroundColor: Colors.white),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteBancal() async {
    setState(() => _isSaving = true);
    try {
      await SupabaseClientConfig.client.from('bancales').delete().eq('id', _bancal.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bancal eliminado'), backgroundColor: Color(0xFF00E676)),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error eliminando bancal: $e'), backgroundColor: Colors.redAccent),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}

