import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../core/supabase_client_config.dart';
import '../models/cultivo.dart';

class CultivoDetailScreen extends StatelessWidget {
  final Cultivo cultivo;

  const CultivoDetailScreen({super.key, required this.cultivo});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF010C08),
      body: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              slivers: [
                _buildSliverAppBar(context),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildCalendarioSiembra(),
                        const SizedBox(height: 20),
                        _buildMarcoPlantacionVisual(),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          _buildActionButtons(context),
        ],
      ),
    );
  }

  Widget _buildSliverAppBar(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 260.0,
      backgroundColor: const Color(0xFF010C08),
      pinned: true,
      elevation: 0,
      automaticallyImplyLeading: false,
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            _buildImagenHeader(),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  stops: const [0.0, 0.45, 1.0],
                  colors: [
                    const Color(0xFF010C08),
                    const Color(0xFF010C08).withOpacity(0.52),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
            Positioned(
              left: 24,
              right: 24,
              bottom: 24,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (cultivo.familia != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00E676).withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFF00E676).withOpacity(0.3)),
                      ),
                      child: Text(
                        cultivo.familia!.toUpperCase(),
                        style: const TextStyle(
                          color: Color(0xFF00E676),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Text(
                          cultivo.nombre,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 36,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      _buildRiegoTag(),
                    ],
                  ),
                ],
              ),
            ),
            Positioned(
              top: MediaQuery.of(context).padding.top + 10,
              left: 20,
              right: 20,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildFloatingButton(
                    icon: Icons.arrow_back_ios_new,
                    onPressed: () => Navigator.pop(context),
                  ),
                  Row(
                    children: [
                      _buildFloatingButton(icon: LucideIcons.heart, onPressed: () {}),
                      const SizedBox(width: 12),
                      _buildFloatingButton(icon: LucideIcons.share2, onPressed: () {}),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRiegoTag() {
    final drops = _riegoDrops(cultivo.riego);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.3),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List<Widget>.generate(3, (index) {
          final active = index < drops;
          return Padding(
            padding: EdgeInsets.only(right: index == 2 ? 0 : 2),
            child: Icon(
              LucideIcons.droplets,
              color: active ? const Color(0xFF00E676) : Colors.white24,
              size: 12,
            ),
          );
        }),
      ),
    );
  }

  int _riegoDrops(String? riego) {
    final key = (riego ?? '').trim().toLowerCase();
    if (key.isEmpty) return 2;
    if (key.contains('alto') || key.contains('frecuente')) return 3;
    if (key.contains('medio') || key.contains('moderado') || key.contains('regular')) return 2;
    if (key.contains('bajo') || key.contains('escaso')) return 1;
    return 2;
  }

  Widget _buildFloatingButton({required IconData icon, required VoidCallback onPressed}) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: const Color(0xFF010C08).withOpacity(0.4),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: IconButton(
        icon: Icon(icon, color: Colors.white, size: 18),
        onPressed: onPressed,
        padding: EdgeInsets.zero,
      ),
    );
  }

  Widget _buildCalendarioSiembra() {
    final meses = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '10', '11', '12'];
    final mesesSemillero = cultivo.mesesSemillero ?? const <int>[];
    final mesesPlantar = cultivo.mesesSiembra ?? const <int>[];
    final mesesCosechar = cultivo.mesesCosecha ?? const <int>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(LucideIcons.calendarDays, 'Calendario de cultivo'),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF0A1F17),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withOpacity(0.05)),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const SizedBox(
                      width: 84,
                      child: Text(
                        'Meses',
                        style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ),
                    ...meses.map(
                      (m) => SizedBox(
                        width: 24,
                        child: Text(
                          m,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _buildCalendarRow(
                  label: 'Semillero',
                  months: mesesSemillero,
                  activeColor: const Color(0xFF4FC3F7),
                ),
                const SizedBox(height: 8),
                _buildCalendarRow(
                  label: 'Plantar',
                  months: mesesPlantar,
                  activeColor: const Color(0xFF84CC16),
                ),
                const SizedBox(height: 8),
                _buildCalendarRow(
                  label: 'Cosechar',
                  months: mesesCosechar,
                  activeColor: const Color(0xFFFF5252),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCalendarRow({
    required String label,
    required List<int> months,
    required Color activeColor,
  }) {
    return Row(
      children: [
        SizedBox(
          width: 84,
          child: Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
        ...List<Widget>.generate(12, (index) {
          final month = index + 1;
          final active = months.contains(month);
          return Container(
            width: 20,
            height: 12,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              color: active ? activeColor : Colors.white.withOpacity(0.06),
              borderRadius: BorderRadius.circular(3),
              border: Border.all(
                color: active ? activeColor : Colors.white.withOpacity(0.1),
                width: 1,
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildMarcoPlantacionVisual() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(LucideIcons.grid, 'Marco de Plantacion'),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          decoration: BoxDecoration(
            color: const Color(0xFF0A1F17),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withOpacity(0.05)),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildPlantIcon(),
                  Container(
                    width: 50,
                    height: 1,
                    color: Colors.white12,
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  _buildPlantIcon(),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                cultivo.marcoPlantaCm != null ? '${cultivo.marcoPlantaCm} cm' : '-- cm',
                style: const TextStyle(
                  color: Color(0xFF00E676),
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: 1,
                height: 20,
                color: Colors.white12,
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Entre lineas: ${cultivo.marcoFilaCm != null ? "${cultivo.marcoFilaCm} cm" : "-- cm"}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPlantIcon() {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: const Color(0xFF00E676).withOpacity(0.1),
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFF00E676).withOpacity(0.2)),
      ),
      child: const Icon(LucideIcons.leaf, color: Color(0xFF00E676), size: 16),
    );
  }

  Widget _buildSectionHeader(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF00E676), size: 20),
        const SizedBox(width: 12),
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF010C08),
        border: Border(top: BorderSide(color: Colors.white.withOpacity(0.05))),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 1,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00E676),
                foregroundColor: const Color(0xFF010C08),
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: () => _showAddToCycleFlow(context),
              icon: const Icon(LucideIcons.plusCircle, size: 18),
              label: const Text('Anadir Ciclo', style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImagenHeader() {
    if (cultivo.imagenUrl != null && cultivo.imagenUrl!.startsWith('http')) {
      return Image.network(
        cultivo.imagenUrl!,
        fit: BoxFit.cover,
        errorBuilder: (c, e, s) => _buildPlaceholderImagen(),
      );
    }

    return Image.asset(
      cultivo.localAssetPath,
      fit: BoxFit.cover,
      errorBuilder: (c, e, s) => _buildPlaceholderImagen(),
    );
  }

  Widget _buildPlaceholderImagen() {
    return Container(
      color: const Color(0xFF0A1F17),
      child: const Center(
        child: Icon(LucideIcons.leaf, size: 64, color: Color(0xFF00E676)),
      ),
    );
  }

  Future<void> _showAddToCycleFlow(BuildContext context) async {
    try {
      final ubicacionesRaw = await SupabaseClientConfig.client
          .from('ubicaciones')
          .select('id, nombre')
          .order('nombre');
      final bancalesRaw = await SupabaseClientConfig.client
          .from('bancales')
          .select('id, nombre, ubicacion_id')
          .order('nombre');

      final huertos = (ubicacionesRaw as List)
          .whereType<Map<String, dynamic>>()
          .map((u) => _HuertoOption(id: u['id'] as int, nombre: u['nombre']?.toString() ?? 'Huerto'))
          .toList();

      final bancales = (bancalesRaw as List)
          .whereType<Map<String, dynamic>>()
          .map(
            (b) => _BancalOption(
              id: b['id'] as int,
              nombre: b['nombre']?.toString() ?? 'Bancal',
              ubicacionId: b['ubicacion_id'] as int,
            ),
          )
          .toList();
      final temporadas = await _fetchTemporadasEnum();

      if (huertos.isEmpty || bancales.isEmpty) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Necesitas al menos un huerto con bancales para crear un ciclo.'),
            backgroundColor: Colors.orangeAccent,
          ),
        );
        return;
      }

      _HuertoOption selectedHuerto = huertos.firstWhere(
        (h) => bancales.any((b) => b.ubicacionId == h.id),
        orElse: () => huertos.first,
      );
      List<_BancalOption> currentBancales = bancales.where((b) => b.ubicacionId == selectedHuerto.id).toList();
      _BancalOption? selectedBancal = currentBancales.isNotEmpty ? currentBancales.first : null;
      DateTime fechaSiembra = DateTime.now();
      final numPlantasController = TextEditingController();
      String selectedTemporada = temporadas.first;
      final formKey = GlobalKey<FormState>();

      final saved = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            backgroundColor: const Color(0xFF0A1F17),
            title: const Text('Anadir Ciclo', style: TextStyle(color: Colors.white)),
            content: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<int>(
                      value: selectedHuerto.id,
                      items: huertos
                          .map((h) => DropdownMenuItem<int>(value: h.id, child: Text(h.nombre)))
                          .toList(),
                      onChanged: (id) {
                        if (id == null) return;
                        setDialogState(() {
                          selectedHuerto = huertos.firstWhere((h) => h.id == id);
                          currentBancales = bancales.where((b) => b.ubicacionId == selectedHuerto.id).toList();
                          selectedBancal = currentBancales.isNotEmpty ? currentBancales.first : null;
                        });
                      },
                      validator: (_) => null,
                      dropdownColor: const Color(0xFF0A1F17),
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Huerto',
                        labelStyle: TextStyle(color: Colors.white54),
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<int>(
                      value: selectedBancal?.id,
                      items: currentBancales
                          .map((b) => DropdownMenuItem<int>(value: b.id, child: Text(b.nombre)))
                          .toList(),
                      onChanged: (id) {
                        if (id == null) return;
                        setDialogState(() {
                          selectedBancal = currentBancales.firstWhere((b) => b.id == id);
                        });
                      },
                      validator: (v) => v == null ? 'Selecciona un bancal' : null,
                      dropdownColor: const Color(0xFF0A1F17),
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Bancal',
                        labelStyle: TextStyle(color: Colors.white54),
                      ),
                    ),
                    if (currentBancales.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 8.0),
                        child: Text(
                          'Este huerto no tiene bancales.',
                          style: TextStyle(color: Colors.orangeAccent, fontSize: 12),
                        ),
                      ),
                    const SizedBox(height: 10),
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: dialogContext,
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
                    TextFormField(
                      controller: numPlantasController,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Nº plantas (opcional)',
                        labelStyle: TextStyle(color: Colors.white54),
                      ),
                      validator: (v) {
                        final txt = (v ?? '').trim();
                        if (txt.isEmpty) return null;
                        final n = int.tryParse(txt);
                        if (n == null || n <= 0) return 'Introduce un entero > 0';
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: selectedTemporada,
                      items: temporadas.map((t) => DropdownMenuItem<String>(value: t, child: Text(t))).toList(),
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
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancelar', style: TextStyle(color: Colors.white54)),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  if (selectedBancal == null) {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      const SnackBar(
                        content: Text('Selecciona un bancal para continuar.'),
                        backgroundColor: Colors.orangeAccent,
                      ),
                    );
                    return;
                  }
                  try {
                    final rawPlants = numPlantasController.text.trim();
                    final numPlantas = rawPlants.isEmpty ? null : int.parse(rawPlants);
                    await SupabaseClientConfig.client.from('ciclos').insert({
                      'bancal_id': selectedBancal!.id,
                      'cultivo_id': cultivo.id,
                      'fecha_siembra': fechaSiembra.toIso8601String(),
                      'estado': 'Activo',
                      'num_plantas': numPlantas,
                      'temporada': selectedTemporada,
                    });
                    if (!dialogContext.mounted) return;
                    Navigator.pop(dialogContext, true);
                  } catch (e) {
                    if (!dialogContext.mounted) return;
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      SnackBar(
                        content: Text('No se pudo guardar el ciclo: $e'),
                        backgroundColor: Colors.redAccent,
                      ),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00E676),
                  foregroundColor: const Color(0xFF010C08),
                ),
                child: const Text('Guardar ciclo'),
              ),
            ],
          ),
        ),
      );

      if (saved == true) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ciclo creado correctamente.'),
            backgroundColor: Color(0xFF00E676),
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error creando ciclo: $e'), backgroundColor: Colors.redAccent),
      );
    }
  }

  Future<List<String>> _fetchTemporadasEnum() async {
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
      if (values.isNotEmpty) return values;
    } catch (_) {}
    return <String>['Primavera', 'Verano', 'Invierno'];
  }
}

class _HuertoOption {
  final int id;
  final String nombre;
  const _HuertoOption({required this.id, required this.nombre});
}

class _BancalOption {
  final int id;
  final String nombre;
  final int ubicacionId;
  const _BancalOption({required this.id, required this.nombre, required this.ubicacionId});
}
