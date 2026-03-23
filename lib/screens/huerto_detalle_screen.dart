import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../models/ubicacion.dart';
import '../models/bancal.dart';
import '../models/ciclo.dart';
import '../models/cultivo.dart';
import '../models/cosecha.dart';
import '../core/supabase_client_config.dart';
import 'bancal_detalle_screen.dart';

class HuertoDetalleScreen extends StatefulWidget {
  final Ubicacion ubicacion;

  const HuertoDetalleScreen({super.key, required this.ubicacion});

  @override
  State<HuertoDetalleScreen> createState() => _HuertoDetalleScreenState();
}

enum BancalViewMode { cards, map }

class _HuertoDetalleScreenState extends State<HuertoDetalleScreen> {
  static const List<String> _zonasClimaticas = <String>[
    'Mediterráneo',
    'Continental',
    'Atlántico',
    'Subtropical',
  ];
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

  bool _isLoading = true;
  List<Bancal> _bancales = [];
  List<Cultivo> _availableCrops = [];
  BancalViewMode _viewMode = BancalViewMode.cards;
  late String _huertoNombre;
  String? _huertoZonaClimatica;
  double? _huertoLatitud;
  double? _huertoLongitud;

  @override
  void initState() {
    super.initState();
    _huertoNombre = widget.ubicacion.nombre;
    _huertoZonaClimatica = _normalizeZonaClimatica(widget.ubicacion.zonaClimatica);
    _huertoLatitud = widget.ubicacion.latitud;
    _huertoLongitud = widget.ubicacion.longitud;
    _fetchBancales();
    _fetchAvailableCrops();
  }

  Future<void> _fetchAvailableCrops() async {
    try {
      final data = await SupabaseClientConfig.client
          .from('cultivos')
          .select()
          .order('nombre');
      
      if (mounted) {
        setState(() {
          _availableCrops = (data as List).map((json) => Cultivo.fromJson(json)).toList();
        });
      }
    } catch (e) {
      print('Error al cargar cultivos: $e');
    }
  }

  Future<void> _fetchBancales() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      print('DEBUG: Iniciando fetch de bancales para ubicacion_id: ${widget.ubicacion.id}');
      
      // Query con Joins reales (RLS ya configurado por el usuario)
      final data = await SupabaseClientConfig.client
          .from('bancales')
          .select('*, ciclos(*, cultivos(*))')
          .eq('ubicacion_id', widget.ubicacion.id);

      print('DEBUG: Datos brutos recibidos: $data');

      if (mounted) {
        setState(() {
          _bancales = (data as List).map((json) {
            try {
              // DEBUG: VerificaciÃ³n de ciclos brutos para este bancal
              print('Ciclos brutos recibidos para bancal ${json['id']}: ${json['ciclos']}');
              
              final b = Bancal.fromJson(json);
              
              // Filtrado en Dart para evitar errores de sintaxis en Postgrest
              final activeCycles = b.ciclos.where((c) => c.estado == 'Activo').toList();
              
              if (activeCycles.isNotEmpty) {
                print('Â¡Datos de policultivo cargados con Ã©xito! Bancal: ${b.nombre}, Cultivos: ${activeCycles.map((c) => c.cultivo?.nombre).toList()}');
              }
              
              return b;
            } catch (e) {
              print('Error mapeando bancal: $e | Datos: $json');
              return null;
            }
          }).whereType<Bancal>().toList();
          
          print('DEBUG: Lista de bancales procesada: ${_bancales.length} elementos');
          _isLoading = false;
        });
      }
    } catch (error) {
      print('Error en _fetchBancales: $error');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al cargar datos reales: $error'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  String _cleanName(String name) {
    return name.replaceAll('_', ' ');
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String _locationLabel() {
    if (_huertoLatitud != null && _huertoLongitud != null) {
      final lat = _huertoLatitud!.toStringAsFixed(4);
      final lon = _huertoLongitud!.toStringAsFixed(4);
      return '$lat, $lon';
    }
    if (_huertoZonaClimatica != null && _huertoZonaClimatica!.isNotEmpty) {
      return _huertoZonaClimatica!;
    }
    return 'Sin ubicacion';
  }

  Future<void> _showEditHuertoDialog() async {
    final formKey = GlobalKey<FormState>();
    final nombreController = TextEditingController(text: _huertoNombre);
    final latController =
        TextEditingController(text: _huertoLatitud == null ? '' : _huertoLatitud.toString());
    final lonController =
        TextEditingController(text: _huertoLongitud == null ? '' : _huertoLongitud.toString());
    String? selectedZona = _safeZonaDropdownValue(_huertoZonaClimatica);

    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF0A1F17),
          title: const Text('Editar huerto', style: TextStyle(color: Colors.white)),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nombreController,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Nombre',
                      labelStyle: TextStyle(color: Colors.white54),
                    ),
                    validator: (value) =>
                        value == null || value.trim().isEmpty ? 'Introduce un nombre' : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: selectedZona,
                    items: _zonasClimaticas
                        .map(
                          (zona) => DropdownMenuItem<String>(
                            value: zona,
                            child: Text(zona, style: const TextStyle(color: Colors.white)),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setDialogState(() => selectedZona = value),
                    validator: (value) =>
                        value == null || value.isEmpty ? 'Selecciona una zona climatica' : null,
                    dropdownColor: const Color(0xFF0A1F17),
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Zona climatica',
                      labelStyle: TextStyle(color: Colors.white54),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: latController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Latitud (opcional)',
                      labelStyle: TextStyle(color: Colors.white54),
                    ),
                    validator: _validateLatitude,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: lonController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Longitud (opcional)',
                      labelStyle: TextStyle(color: Colors.white54),
                    ),
                    validator: _validateLongitude,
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

                final latText = latController.text.trim();
                final lonText = lonController.text.trim();
                if (latText.isEmpty != lonText.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Latitud y longitud deben ir juntas.'),
                      backgroundColor: Colors.orangeAccent,
                    ),
                  );
                  return;
                }

                final lat = latText.isEmpty ? null : _parseCoordinate(latText);
                final lon = lonText.isEmpty ? null : _parseCoordinate(lonText);

                Navigator.pop(context);
                await _updateHuerto(
                  nombre: nombreController.text.trim(),
                  zonaClimatica: selectedZona!,
                  latitud: lat,
                  longitud: lon,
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

  Future<void> _updateHuerto({
    required String nombre,
    required String zonaClimatica,
    required double? latitud,
    required double? longitud,
  }) async {
    try {
      await SupabaseClientConfig.client.from('ubicaciones').update({
        'nombre': nombre,
        'zona_climatica': zonaClimatica,
        'latitud': latitud,
        'longitud': longitud,
      }).eq('id', widget.ubicacion.id);

      if (!mounted) return;
      setState(() {
        _huertoNombre = nombre;
        _huertoZonaClimatica = _normalizeZonaClimatica(zonaClimatica);
        _huertoLatitud = latitud;
        _huertoLongitud = longitud;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Huerto actualizado.'),
          backgroundColor: Color(0xFF00E676),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error actualizando huerto: $e'), backgroundColor: Colors.redAccent),
      );
    }
  }

  Future<void> _confirmDeleteHuerto() async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0A1F17),
        title: const Text('Eliminar huerto', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Esta accion eliminara el huerto. Si tiene bancales asociados, la base puede bloquear el borrado.',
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
              await _deleteHuerto();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF5252),
              foregroundColor: Colors.white,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteHuerto() async {
    try {
      await SupabaseClientConfig.client.from('ubicaciones').delete().eq('id', widget.ubicacion.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Huerto eliminado.'), backgroundColor: Color(0xFF00E676)),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error eliminando huerto: $e'), backgroundColor: Colors.redAccent),
      );
    }
  }

  String? _validateLatitude(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final lat = _parseCoordinate(text);
    if (lat == null) return 'Formato invalido';
    if (lat < -90 || lat > 90) return 'Rango -90 a 90';
    return null;
  }

  String? _normalizeZonaClimatica(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    if (_zonasClimaticas.contains(value)) return value;
    if (value == 'Mediterraneo' || value == 'MediterrÃ¡neo') return 'Mediterráneo';
    if (value == 'Atlantico' || value == 'AtlÃ¡ntico') return 'Atlántico';
    return null;
  }

  String? _safeZonaDropdownValue(String? value) {
    final normalized = _normalizeZonaKey(value);
    if (normalized == null) return null;
    for (final zona in _zonasClimaticas) {
      if (_normalizeZonaKey(zona) == normalized) return zona;
    }
    return null;
  }

  String? _normalizeZonaKey(String? value) {
    if (value == null) return null;
    var v = value.trim().toLowerCase();
    if (v.isEmpty) return null;
    v = v
        .replaceAll('Ã¡', 'a')
        .replaceAll('á', 'a')
        .replaceAll('Ã©', 'e')
        .replaceAll('é', 'e')
        .replaceAll('Ã­', 'i')
        .replaceAll('í', 'i')
        .replaceAll('Ã³', 'o')
        .replaceAll('ó', 'o')
        .replaceAll('Ãº', 'u')
        .replaceAll('ú', 'u');
    return v;
  }

  String? _validateLongitude(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final lon = _parseCoordinate(text);
    if (lon == null) return 'Formato invalido';
    if (lon < -180 || lon > 180) return 'Rango -180 a 180';
    return null;
  }

  double? _parseCoordinate(String input) {
    return double.tryParse(input.replaceAll(',', '.'));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF010C08),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _cleanName(_huertoNombre),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            color: const Color(0xFF0A1F17),
            icon: const Icon(LucideIcons.moreVertical, color: Colors.white70, size: 20),
            onSelected: (value) {
              if (value == 'edit') {
                _showEditHuertoDialog();
              } else if (value == 'delete') {
                _confirmDeleteHuerto();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem<String>(
                value: 'edit',
                child: Text('Editar huerto', style: TextStyle(color: Colors.white)),
              ),
              PopupMenuItem<String>(
                value: 'delete',
                child: Text('Eliminar huerto', style: TextStyle(color: Color(0xFFFF5252))),
              ),
            ],
          ),
          IconButton(
            onPressed: () {
              setState(() {
                _viewMode = _viewMode == BancalViewMode.cards 
                    ? BancalViewMode.map 
                    : BancalViewMode.cards;
              });
            },
            icon: Icon(
              _viewMode == BancalViewMode.cards ? LucideIcons.map : LucideIcons.layoutGrid,
              color: const Color(0xFF00E676),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF00E676)))
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 24.0),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildHeaderBadge(LucideIcons.mapPin, _locationLabel()),
                          const SizedBox(width: 8),
                          // Contador dinÃ¡mico basado en el length real de la lista
                          _buildHeaderBadge(LucideIcons.layers, '${_bancales.length} Bancales'),
                          const SizedBox(width: 8),
                          _buildHeaderBadge(
                            LucideIcons.cloudSun,
                            _huertoZonaClimatica == null || _huertoZonaClimatica!.isEmpty
                                ? 'Sin zona'
                                : _huertoZonaClimatica!,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_bancales.isEmpty)
                    _buildEmptyState()
                  else
                    Expanded(
                      child: _viewMode == BancalViewMode.cards 
                        ? _buildCardsView() 
                        : _buildMapView(),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildHeaderBadge(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: const Color(0xFF00E676), size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardsView() {
    final sortedBancales = [..._bancales]
      ..sort((a, b) => _occupancyPct(b).compareTo(_occupancyPct(a)));

    return ListView.separated(
      itemCount: sortedBancales.length + 1,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index < sortedBancales.length) {
          return _buildBancalCard(sortedBancales[index]);
        }
        return _buildAddBancalCard();
      },
    );
  }

  Widget _buildMapView() {
    return SingleChildScrollView(
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: _bancales.map((b) => _buildMapItem(b)).toList(),
      ),
    );
  }

  Widget _buildMapItem(Bancal bancal) {
    final bool isLibre = bancal.ciclos.where((c) => c.estado == 'Activo').isEmpty;
    // Escala base por metro
    const double scale = 30.0;
    final double width = (bancal.ancho > 0 ? bancal.ancho : 1.0) * scale;
    final double height = (bancal.largo > 0 ? bancal.largo : 1.0) * scale;

    return InkWell(
      onTap: () async {
        final changed = await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => BancalDetalleScreen(bancal: bancal)),
        );
        if (changed == true) {
          _fetchBancales();
        }
      },
      onLongPress: () => _showBancalActionModal(bancal),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: width,
        height: height,
        constraints: const BoxConstraints(minWidth: 60, minHeight: 40),
        decoration: BoxDecoration(
          color: isLibre 
              ? const Color(0xFF00E676).withOpacity(0.2) 
              : Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isLibre ? const Color(0xFF00E676) : Colors.white24,
            width: 2,
          ),
        ),
        child: Center(
          child: Text(
            _cleanName(bancal.nombre),
            style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Expanded(
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(LucideIcons.layoutGrid, size: 64, color: Colors.white.withOpacity(0.1)),
            const SizedBox(height: 24),
            const Text(
              'Este huerto aÃºn estÃ¡ vacÃ­o.',
              style: TextStyle(color: Colors.white70, fontSize: 18, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            const Text(
              'Â¡Crea tu primer bancal!',
              style: TextStyle(color: Colors.white38, fontSize: 14),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: _showCreateBancalDialog,
              icon: const Icon(Icons.add),
              label: const Text('AÃ±adir Bancal'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00E676),
                foregroundColor: const Color(0xFF010C08),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBancalCard(Bancal bancal) {
    final activeCycles = bancal.ciclos.where((c) => c.estado == 'Activo').toList();
    final bool isLibre = activeCycles.isEmpty;
    final (_, occupancyPct) = _calculateOccupancy(bancal);
    final riego = (bancal.sistemaRiego == null || bancal.sistemaRiego!.trim().isEmpty)
        ? 'No definido'
        : bancal.sistemaRiego!;

    Color statusColor = const Color(0xFF00E676);
    if (occupancyPct > 90) {
      statusColor = const Color(0xFFFF5252);
    } else if (occupancyPct > 0) {
      statusColor = const Color(0xFFFF9800);
    }

    return InkWell(
      onTap: () async {
        final changed = await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => BancalDetalleScreen(bancal: bancal)),
        );
        if (changed == true) {
          _fetchBancales();
        }
      },
      onLongPress: () => _showBancalActionModal(bancal),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          color: isLibre ? const Color(0xFF0C1D18) : statusColor.withOpacity(0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isLibre ? statusColor.withOpacity(0.05) : statusColor.withOpacity(0.2),
            width: isLibre ? 1 : 1.5,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      bancal.nombre.toLowerCase().contains('bancal') ? bancal.nombre : 'Bancal ${bancal.nombre}',
                      style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: statusColor.withOpacity(0.35)),
                    ),
                    child: Text(
                      isLibre ? 'LIBRE' : '${occupancyPct.toStringAsFixed(0)}% OCUPADO',
                      style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: occupancyPct / 100,
                  backgroundColor: Colors.white.withOpacity(0.05),
                  color: statusColor,
                  minHeight: 4,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(LucideIcons.maximize, color: Colors.white38, size: 12),
                  const SizedBox(width: 5),
                  Text(
                    '${bancal.area.toStringAsFixed(1)}m²',
                    style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(width: 14),
                  const Icon(LucideIcons.droplets, color: Colors.white38, size: 12),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      riego,
                      style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w500),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (activeCycles.isNotEmpty)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: activeCycles.take(4).map((cycle) => _buildCycleChip(cycle, statusColor)).toList(),
                )
              else
                const Text(
                  'Sin ciclos activos',
                  style: TextStyle(color: Colors.white38, fontSize: 11),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCycleChip(Ciclo cycle, Color accentColor) {
    final cultivoNombre = cycle.cultivo?.nombre ?? 'Cultivo';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accentColor.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildCycleAvatar(cycle),
          const SizedBox(width: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 110),
            child: Text(
              cultivoNombre,
              style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCycleAvatar(Ciclo cycle) {
    final imageRef = cycle.cultivo?.imagenUrl;
    final fallbackName = cycle.cultivo?.nombre ?? 'cultivo';
    final imagePath = _resolveCultivoAssetPath(imageRef, fallbackName);

    return Container(
      width: 20,
      height: 20,
      decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF0A1F17)),
      clipBehavior: Clip.antiAlias,
      child: imageRef != null && imageRef.startsWith('http')
          ? Image.network(
              imageRef,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const Icon(LucideIcons.leaf, size: 12, color: Colors.white38),
            )
          : Image.asset(
              imagePath,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const Icon(LucideIcons.leaf, size: 12, color: Colors.white38),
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
    if (noAccents == 'arandano') return 'arándano';
    if (noAccents == 'calabacin') return 'calabacín';
    if (noAccents == 'calcot') return 'calçot';
    if (noAccents == 'rabano') return 'rábano';
    if (noAccents == 'rucula') return 'rúcula';
    final normalized = noAccents
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    return normalized.isEmpty ? 'cultivo' : normalized;
  }

  (double, double) _calculateOccupancy(Bancal bancal) {
    double totalUsedArea = 0;
    final activeCycles = bancal.ciclos.where((c) => c.estado == 'Activo').toList();
    
    for (var cycle in activeCycles) {
      if (cycle.numPlantas != null && cycle.cultivo != null) {
        final double mp = (cycle.cultivo!.marcoPlantaCm ?? 30).toDouble();
        final double mf = (cycle.cultivo!.marcoFilaCm ?? 30).toDouble();
        final double areaPerPlant = (mp * mf) / 10000.0;
        totalUsedArea += cycle.numPlantas! * areaPerPlant;
      }
    }
    
    final double totalArea = bancal.area > 0 ? bancal.area : 5.0;
    
    double percentage = (totalUsedArea / totalArea) * 100;
    return (totalUsedArea, percentage > 100 ? 100.0 : percentage);
  }

  double _occupancyPct(Bancal bancal) {
    final (_, pct) = _calculateOccupancy(bancal);
    return pct;
  }

  Widget _buildStatusBadge(bool isLibre, bool isPolicultivo) {
    String label = 'LIBRE';
    Color color = const Color(0xFF00E676);
    if (!isLibre) {
      label = isPolicultivo ? 'POLICULTIVO' : 'OCUPADO';
      color = const Color(0xFFFF5252);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  void _showBancalActionModal(Bancal bancal) {
    final activeCycles = bancal.ciclos.where((c) => c.estado == 'Activo').toList();
    final bool isLibre = activeCycles.isEmpty;
    final bool isPolicultivo = activeCycles.length >= 2;
    Cultivo? selectedCrop;
    DateTime selectedDate = DateTime.now();
    TextEditingController numPlantasController = TextEditingController();
    String selectedTemporada = 'Primavera';
    final List<String> temporadas = ['Primavera', 'Verano', 'Invierno'];

    bool showSowingForm = isLibre; // Por defecto fuera si estÃ¡ libre

    showModalBottomSheet(
      context: context,
      isScrollControlled: true, 
      backgroundColor: const Color(0xFF0A1F17),
      barrierColor: Colors.black54,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: StatefulBuilder(
            builder: (context, setModalState) {
              return SafeArea(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0), 
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: Colors.white10,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Icon(
                              isLibre ? LucideIcons.sprout : LucideIcons.checkCircle,
                              color: isLibre ? const Color(0xFF00E676) : const Color(0xFFFF5252),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              isLibre ? 'Nueva Siembra' : 'Gestionar Bancal',
                              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const SizedBox(height: 8),
                        
                        // Obtenemos los valores de ocupaciÃ³n actuales
                        Builder(builder: (context) {
                          final (usedArea, occupancyPct) = _calculateOccupancy(bancal);
                          
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // 1. LISTA DE CULTIVOS ACTIVOS (Si existen)
                              if (activeCycles.isNotEmpty) ...[
                                const Text(
                                  'Cultivos activos:',
                                  style: TextStyle(color: Colors.white70, fontSize: 14),
                                ),
                                const SizedBox(height: 12),
                                ...activeCycles.map((cycle) {
                                  final double mp = (cycle.cultivo?.marcoPlantaCm ?? 30).toDouble();
                                  final double mf = (cycle.cultivo?.marcoFilaCm ?? 30).toDouble();
                                  final double cropArea = (cycle.numPlantas ?? 0) * (mp * mf) / 10000.0;
                                  
                                  return Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                    margin: const EdgeInsets.only(bottom: 8),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.05),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(color: Colors.white.withOpacity(0.02)),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(LucideIcons.leaf, color: Color(0xFF00E676), size: 18),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                '${cycle.cultivo?.nombre ?? 'Cultivo'} (${cropArea.toStringAsFixed(1)}mÂ²)',
                                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                              ),
                                              Text(
                                                'Sembrado el ${_formatDate(cycle.fechaSiembra)}',
                                                style: const TextStyle(color: Colors.white38, fontSize: 11),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              onPressed: () => _showPartialHarvestDialog(cycle),
                                              icon: const Icon(LucideIcons.shoppingCart, color: Color(0xFF00E676), size: 18),
                                              tooltip: 'Cosecha Parcial',
                                              padding: const EdgeInsets.symmetric(horizontal: 4),
                                              constraints: const BoxConstraints(),
                                            ),
                                            IconButton(
                                              onPressed: () => _showPartialHarvestDialog(cycle, isFinalHarvest: true),
                                              icon: const Icon(LucideIcons.trash2, color: Color(0xFFFF5252), size: 18),
                                              tooltip: 'Finalizar Ciclo / Arrancar',
                                              padding: const EdgeInsets.symmetric(horizontal: 4),
                                              constraints: const BoxConstraints(),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                                
                                const SizedBox(height: 16),
                                if (occupancyPct < 100) ...[
                                  const Divider(color: Colors.white10),
                                  const SizedBox(height: 8),
                                ],
                              ],
                              
                              // 2. FORMULARIO DE NUEVA SIEMBRA (Si hay espacio)
                              if (occupancyPct < 100) ...[
                                InkWell(
                                  onTap: () => setModalState(() => showSowingForm = !showSowingForm),
                                  borderRadius: BorderRadius.circular(12),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                                    child: Row(
                                      children: [
                                        Icon(
                                          showSowingForm ? LucideIcons.minusCircle : LucideIcons.plusCircle, 
                                          color: const Color(0xFF00E676), 
                                          size: 20
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            isLibre ? 'Nueva Siembra' : 'AÃ±adir Cultivo (Libre: ${(5.0 - usedArea).toStringAsFixed(1)}mÂ²)',
                                            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                        Icon(
                                          showSowingForm ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                                          color: Colors.white38,
                                          size: 16,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                
                                if (showSowingForm) ...[
                                  const SizedBox(height: 16),
                                  const Text(
                                    'Selecciona un cultivo:',
                                    style: TextStyle(color: Colors.white70, fontSize: 14),
                                  ),
                                  const SizedBox(height: 12),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 16),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.05),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(color: Colors.white10),
                                    ),
                                    child: DropdownButtonHideUnderline(
                                      child: DropdownButton<Cultivo>(
                                        dropdownColor: const Color(0xFF122C21),
                                        value: selectedCrop,
                                        hint: const Text('Elegir cultivo...', style: TextStyle(color: Colors.white24)),
                                        isExpanded: true,
                                        icon: const Icon(LucideIcons.chevronDown, color: Color(0xFF00E676), size: 16),
                                        items: _availableCrops.map<DropdownMenuItem<Cultivo>>((Cultivo crop) {
                                          return DropdownMenuItem<Cultivo>(
                                            value: crop,
                                            child: Text(crop.nombre, style: const TextStyle(color: Colors.white)),
                                          );
                                        }).toList(),
                                        onChanged: (val) {
                                          setModalState(() => selectedCrop = val);
                                        },
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Text('Temporada:', style: TextStyle(color: Colors.white70, fontSize: 12)),
                                            const SizedBox(height: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 12),
                                              decoration: BoxDecoration(
                                                color: Colors.white.withOpacity(0.05),
                                                borderRadius: BorderRadius.circular(12),
                                                border: Border.all(color: Colors.white10),
                                              ),
                                              child: DropdownButtonHideUnderline(
                                                child: DropdownButton<String>(
                                                  dropdownColor: const Color(0xFF122C21),
                                                  value: selectedTemporada,
                                                  isExpanded: true,
                                                  items: temporadas.map((t) => DropdownMenuItem(value: t, child: Text(t, style: const TextStyle(color: Colors.white, fontSize: 12)))).toList(),
                                                  onChanged: (v) => setModalState(() => selectedTemporada = v ?? selectedTemporada),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Text('Plantas:', style: TextStyle(color: Colors.white70, fontSize: 12)),
                                            const SizedBox(height: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 12),
                                              decoration: BoxDecoration(
                                                color: Colors.white.withOpacity(0.05),
                                                borderRadius: BorderRadius.circular(12),
                                                border: Border.all(color: Colors.white10),
                                              ),
                                              child: TextField(
                                                controller: numPlantasController,
                                                keyboardType: TextInputType.number,
                                                style: const TextStyle(color: Colors.white, fontSize: 12),
                                                decoration: const InputDecoration(border: InputBorder.none, hintText: '0', hintStyle: TextStyle(color: Colors.white24)),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  InkWell(
                                    onTap: () async {
                                      final picked = await showDatePicker(
                                        context: context,
                                        initialDate: selectedDate,
                                        firstDate: DateTime(2000),
                                        lastDate: DateTime(2101),
                                        builder: (context, child) => Theme(
                                          data: ThemeData.dark().copyWith(
                                            colorScheme: const ColorScheme.dark(primary: Color(0xFF00E676), onPrimary: Colors.black, surface: Color(0xFF122C21), onSurface: Colors.white),
                                          ),
                                          child: child!,
                                        ),
                                      );
                                      if (picked != null) setModalState(() => selectedDate = picked);
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.05),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: Colors.white10),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(LucideIcons.calendar, color: Color(0xFF00E676), size: 16),
                                          const SizedBox(width: 12),
                                          Text(_formatDate(selectedDate), style: const TextStyle(color: Colors.white, fontSize: 12)),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      onPressed: selectedCrop == null 
                                        ? null 
                                        : () => _sowCrop(bancal, selectedCrop!, selectedDate, int.tryParse(numPlantasController.text), selectedTemporada),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF00E676),
                                        foregroundColor: const Color(0xFF010C08),
                                        padding: const EdgeInsets.symmetric(vertical: 16),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                        disabledBackgroundColor: Colors.white10,
                                      ),
                                      child: const Text('Confirmar Siembra', style: TextStyle(fontWeight: FontWeight.bold)),
                                    ),
                                  ),
                                ],
                              ] else ...[
                                const Center(
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(vertical: 32),
                                    child: Column(
                                      children: [
                                        Icon(LucideIcons.alertTriangle, color: Color(0xFFFF5252), size: 32),
                                        SizedBox(height: 12),
                                        Text(
                                          'Bancal completo (100% ocupaciÃ³n)',
                                          style: TextStyle(color: Color(0xFFFF5252), fontWeight: FontWeight.bold),
                                        ),
                                        Text(
                                          'Libera espacio para aÃ±adir mÃ¡s cultivos.',
                                          style: TextStyle(color: Colors.white38, fontSize: 11),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                              
                              if (activeCycles.isNotEmpty) ...[
                                const SizedBox(height: 24),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed: () => _harvestAllCrops(activeCycles),
                                    icon: const Icon(LucideIcons.checkSquare, size: 16),
                                    label: const Text('Cosechar Todo el Bancal', style: TextStyle(fontWeight: FontWeight.bold)),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xFFFF5252),
                                      side: const BorderSide(color: Color(0xFFFF5252)),
                                      padding: const EdgeInsets.symmetric(vertical: 14),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _sowCrop(Bancal bancal, Cultivo cultivo, DateTime fechaSiembra, int? numPlantas, String temporada) async {
    // 1. Validar espacio
    if (numPlantas != null) {
      final (currentUsed, _) = _calculateOccupancy(bancal);
      final double mp = (cultivo.marcoPlantaCm ?? 30).toDouble();
      final double mf = (cultivo.marcoFilaCm ?? 30).toDouble();
      final neededArea = numPlantas * (mp * mf / 10000.0);
      
      if (currentUsed + neededArea > bancal.area + 0.01) { // +- margen de error
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Â¡Espacio insuficiente! Necesitas ${neededArea.toStringAsFixed(2)}mÂ² y solo quedan ${(bancal.area - currentUsed).toStringAsFixed(2)}mÂ² disponibles.'),
            backgroundColor: const Color(0xFFFF5252),
          ),
        );
        return; // No cerramos el modal para que el usuario pueda ajustar el nÃºmero
      }
    }

    Navigator.pop(context); // Close modal
    setState(() => _isLoading = true);
    
    final payload = {
      'bancal_id': bancal.id,
      'cultivo_id': cultivo.id,
      'fecha_siembra': fechaSiembra.toIso8601String(),
      'estado': 'Activo',
      if (numPlantas != null) 'num_plantas': numPlantas,
      'temporada': temporada,
    };
    
    print('JSON a Enviar a ciclos: $payload');
    
    try {
      await SupabaseClientConfig.client.from('ciclos').insert(payload);
      
      print('Â¡Siembra realizada con Ã©xito en ${bancal.nombre}!');
      await _fetchBancales(); // Refresh data and wait for it
    } catch (e) {
      print('Error al sembrar: $e');
      String errorMsg = 'Error al sembrar';
      if (e.toString().contains('42501')) {
        errorMsg = 'Permiso denegado (RLS). Verifica tu conexiÃ³n o permisos.';
      } else {
        errorMsg = 'Error al sembrar: $e';
      }
      
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMsg), backgroundColor: Colors.redAccent),
        );
      }
    }
  }


  Future<void> _harvestAllCrops(List<Ciclo> cycles) async {
    Navigator.pop(context); // Close modal
    setState(() => _isLoading = true);
    
    try {
      final ids = cycles.map((c) => c.id).toList();
      final updateData = {
        'estado': 'Cerrado',
        'fecha_fin': DateTime.now().toIso8601String(),
      };
      print('DEBUG: Finalizando mÃºltiplos ciclos con: $updateData en IDs: $ids');
      await SupabaseClientConfig.client
          .from('ciclos')
          .update(updateData)
          .inFilter('id', ids);
      
      print('Â¡Todo el bancal cosechado con Ã©xito!');
      await _fetchBancales(); // Refresh data and wait
    } catch (e) {
      print('Error al cosechar todo: $e');
      String errorMsg = 'Error al cosechar todo';
      if (e.toString().contains('42501')) {
        errorMsg = 'Permiso denegado (RLS). Verifica tu conexiÃ³n o permisos.';
      } else {
        errorMsg = 'Error al cosechar todo: $e';
      }

      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMsg), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  Future<void> _showCreateBancalDialog() async {
    final formKey = GlobalKey<FormState>();
    final nombreController = TextEditingController();
    final anchoController = TextEditingController();
    final largoController = TextEditingController();
    String? selectedRiego = _sistemasRiego.first;
    String? selectedSuelo = _tiposSuelo.first;

    await showDialog<void>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF0A1F17),
          title: const Text('Nuevo bancal', style: TextStyle(color: Colors.white)),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildBancalInput(nombreController, 'Nombre', validator: _requiredText),
                  const SizedBox(height: 10),
                  _buildBancalInput(largoController, 'Largo (m)', number: true, validator: _positiveDecimal),
                  const SizedBox(height: 10),
                  _buildBancalInput(anchoController, 'Ancho (m)', number: true, validator: _positiveDecimal),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: selectedRiego,
                    items: _sistemasRiego.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                    onChanged: (v) => setDialogState(() => selectedRiego = v),
                    validator: (v) => v == null || v.isEmpty ? 'Selecciona sistema de riego' : null,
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
                    validator: (v) => v == null || v.isEmpty ? 'Selecciona tipo de suelo' : null,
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
                await _createBancal(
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
              child: const Text('Crear'),
            ),
          ],
        ),
      ),
    );
  }

  TextFormField _buildBancalInput(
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

  String? _requiredText(String? value) {
    if (value == null || value.trim().isEmpty) return 'Campo obligatorio';
    return null;
  }

  String? _positiveDecimal(String? value) {
    if (value == null || value.trim().isEmpty) return 'Campo obligatorio';
    final parsed = double.tryParse(value.replaceAll(',', '.'));
    if (parsed == null || parsed <= 0) return 'Debe ser mayor que 0';
    return null;
  }

  Future<void> _createBancal({
    required String nombre,
    required double largo,
    required double ancho,
    required String riego,
    required String suelo,
  }) async {
    setState(() => _isLoading = true);
    try {
      await SupabaseClientConfig.client.from('bancales').insert({
        'ubicacion_id': widget.ubicacion.id,
        'nombre': nombre,
        'ancho_m': ancho,
        'largo_m': largo,
        'sistema_riego': riego.isEmpty ? null : riego,
        'tipo_suelo': suelo.isEmpty ? null : suelo,
      });
      await _fetchBancales();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bancal creado.'), backgroundColor: Color(0xFF00E676)),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error creando bancal: $e'), backgroundColor: Colors.redAccent),
      );
    }
  }

  Widget _buildAddBancalCard() {
    return InkWell(
      onTap: () {
        _showCreateBancalDialog();
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: 120,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.01),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFF00E676).withOpacity(0.1),
            style: BorderStyle.solid,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_circle_outline, color: const Color(0xFF00E676).withOpacity(0.3), size: 24),
            const SizedBox(height: 4),
            const Text(
              'AÃ±adir',
              style: TextStyle(color: Color(0xFF00E676), fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showPartialHarvestDialog(Ciclo cycle, {bool isFinalHarvest = false}) async {
    final TextEditingController pesoController = TextEditingController();
    final TextEditingController unidadesController = TextEditingController();
    final TextEditingController observacionesController = TextEditingController();
    DateTime fechaCosecha = DateTime.now();

    return showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF0A1F17),
          title: Text(
            isFinalHarvest ? 'Finalizar Cultivo: ${cycle.cultivo?.nombre}' : 'Cosecha Parcial: ${cycle.cultivo?.nombre}', 
            style: const TextStyle(color: Colors.white)
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isFinalHarvest)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 16.0),
                    child: Text(
                      'Introduce la cosecha final antes de cerrar el ciclo del cultivo.',
                      style: TextStyle(color: Colors.white38, fontSize: 12),
                    ),
                  ),
                TextField(
                  controller: pesoController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Peso (kg)',
                    labelStyle: TextStyle(color: Colors.white54),
                    enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white10)),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: unidadesController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Unidades',
                    labelStyle: const TextStyle(color: Colors.white54),
                    enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.white10)),
                  ),
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: () async {
                    final DateTime? picked = await showDatePicker(
                      context: context,
                      initialDate: fechaCosecha,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2101),
                      builder: (context, child) => Theme(
                        data: ThemeData.dark().copyWith(
                          colorScheme: const ColorScheme.dark(
                            primary: Color(0xFF00E676),
                            onPrimary: Colors.black,
                            surface: Color(0xFF122C21),
                            onSurface: Colors.white,
                          ),
                        ),
                        child: child!,
                      ),
                    );
                    if (picked != null) {
                      setDialogState(() => fechaCosecha = picked);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: Colors.white10)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Fecha Cosecha:', style: TextStyle(color: Colors.white54)),
                        Text(
                          '${fechaCosecha.day}/${fechaCosecha.month}/${fechaCosecha.year}',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: observacionesController,
                  maxLines: 3,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Observaciones',
                    labelStyle: TextStyle(color: Colors.white54),
                    enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white10)),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context), 
              child: const Text('Cancelar', style: TextStyle(color: Colors.white54))
            ),
            ElevatedButton(
              onPressed: () {
                final double peso = double.tryParse(pesoController.text) ?? 0.0;
                final int unds = int.tryParse(unidadesController.text) ?? 0;
                
                // En cosecha final permitimos registrar aunque sea 0 (para cerrar el ciclo simplemente)
                if (isFinalHarvest || peso > 0 || unds > 0) {
                  Navigator.pop(context); // Cierra el diÃ¡logo de cosecha
                  
                  // Si es final harvest, tambiÃ©n cerramos el modal de gestiÃ³n del bancal si estÃ¡ abierto
                  if (isFinalHarvest) {
                    Navigator.pop(context); 
                  }
                  
                  _recordHarvest(
                    cycle, 
                    peso, 
                    unds, 
                    fechaCosecha, 
                    observacionesController.text,
                    shouldCloseCycle: isFinalHarvest
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: isFinalHarvest ? const Color(0xFFFF5252) : const Color(0xFF00E676), 
                foregroundColor: isFinalHarvest ? Colors.white : Colors.black
              ),
              child: Text(isFinalHarvest ? 'Finalizar y Registrar' : 'Registrar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _recordHarvest(Ciclo cycle, double pesoKg, int unidades, DateTime fechaCosecha, String observaciones, {bool shouldCloseCycle = false}) async {
    setState(() => _isLoading = true);
    try {
      // 1. Insertar la cosecha (solo si hay datos reales o es final harvest para documentar)
      if (pesoKg > 0 || unidades > 0 || observaciones.isNotEmpty) {
        final harvestData = {
          'ciclo_id': cycle.id,
          'peso_kg': pesoKg,
          'unidades': unidades,
          'fecha_cosecha': fechaCosecha.toIso8601String().split('T')[0],
          'observaciones': observaciones.isEmpty ? null : observaciones,
        };
        print('DEBUG: Insertando en cosechas: $harvestData');
        await SupabaseClientConfig.client.from('cosechas').insert(harvestData);
      }

      // 2. Cerrar el ciclo si se requiere
      if (shouldCloseCycle) {
        final updateData = {
          'estado': 'Cerrado',
          'fecha_fin': DateTime.now().toIso8601String(),
        };
        print('DEBUG: Finalizando ciclo tras cosecha con: $updateData en ID: ${cycle.id}');
        await SupabaseClientConfig.client
            .from('ciclos')
            .update(updateData)
            .eq('id', cycle.id);
      }
      
      if (mounted) {
        await _fetchBancales();
        setState(() => _isLoading = false);
        
        String snackMsg = shouldCloseCycle 
          ? 'Â¡Cultivo finalizado y cosecha registrada!'
          : 'Â¡Cosecha de ${cycle.cultivo?.nombre} registrada!';
          
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(snackMsg),
            backgroundColor: const Color(0xFF00E676),
          ),
        );
      }
    } catch (e) {
      print('Error al registrar cosecha: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error al registrar cosecha'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }
}


