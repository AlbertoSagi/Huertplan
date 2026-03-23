import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../models/ubicacion.dart';
import '../core/supabase_client_config.dart';
import '../screens/nueva_ubicacion_screen.dart';
import '../screens/huerto_detalle_screen.dart';

class UbicacionesDashboard extends StatefulWidget {
  const UbicacionesDashboard({super.key});

  @override
  State<UbicacionesDashboard> createState() => _UbicacionesDashboardState();
}

class _UbicacionesDashboardState extends State<UbicacionesDashboard> {
  bool _isLoading = true;
  List<Ubicacion> _ubicaciones = [];

  @override
  void initState() {
    super.initState();
    _fetchUbicaciones();
  }

  Future<void> _fetchUbicaciones() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    
    try {
      // Consulta base estable: ubicaciones primero.
      final ubicacionesRaw = await SupabaseClientConfig.client
          .from('ubicaciones')
          .select();

      if (mounted) {
        final List<Map<String, dynamic>> ubicacionesList = (ubicacionesRaw as List)
            .whereType<Map<String, dynamic>>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();

        // Intentamos enriquecer con bancales/ciclos; si falla, mostramos igual las ubicaciones.
        try {
          if (ubicacionesList.isNotEmpty) {
            final ids = ubicacionesList
                .map((u) => u['id'])
                .where((id) => id != null)
                .toList();

            if (ids.isNotEmpty) {
              final bancalesRaw = await SupabaseClientConfig.client
                  .from('bancales')
                  .select('*, ciclos(*)')
                  .inFilter('ubicacion_id', ids);

              final Map<int, List<Map<String, dynamic>>> byUbicacion = {};
              for (final item in (bancalesRaw as List).whereType<Map<String, dynamic>>()) {
                final ubicacionId = item['ubicacion_id'];
                if (ubicacionId is! int) continue;
                byUbicacion.putIfAbsent(ubicacionId, () => <Map<String, dynamic>>[]).add(
                      Map<String, dynamic>.from(item),
                    );
              }

              for (final u in ubicacionesList) {
                final id = u['id'];
                if (id is int) {
                  u['bancales'] = byUbicacion[id] ?? <Map<String, dynamic>>[];
                }
              }
            }
          }
        } catch (e) {
          debugPrint('Error enriqueciendo ubicaciones con bancales/ciclos: $e');
          for (final u in ubicacionesList) {
            u['bancales'] = <Map<String, dynamic>>[];
          }
        }

        setState(() {
          _ubicaciones = ubicacionesList
              .map((json) {
                try {
                  return Ubicacion.fromJson(json);
                } catch (e) {
                  debugPrint('Error parseando ubicacion ${json['id']}: $e');
                  return null;
                }
              })
              .whereType<Ubicacion>()
              .toList();
          _isLoading = false;
        });
      }
    } catch (error) {
      debugPrint('Error fetch ubicaciones: $error');
      if (mounted) {
        setState(() {
          _ubicaciones = [];
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Mis huertos',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                onPressed: () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const NuevaUbicacionScreen()),
                  );
                  if (result == true) _fetchUbicaciones();
                },
                icon: const Icon(Icons.add_circle_outline, color: Color(0xFF00E676), size: 24),
              ),
            ],
          ),
        ),
        if (_isLoading)
          const Padding(
            padding: EdgeInsets.all(40.0),
            child: Center(child: CircularProgressIndicator(color: Color(0xFF00E676))),
          )
        else if (_ubicaciones.isEmpty)
          Padding(
            padding: const EdgeInsets.all(32.0),
            child: Center(
              child: Column(
                children: [
                  Icon(LucideIcons.map, color: Colors.white10, size: 48),
                  const SizedBox(height: 16),
                  const Text(
                    'No se encontraron huertos registrados.',
                    style: TextStyle(color: Colors.white54, fontSize: 13),
                  ),
                ],
              ),
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 24),
            itemCount: _ubicaciones.length,
            itemBuilder: (context, index) {
              return _buildUbicacionCard(_ubicaciones[index]);
            },
          ),
      ],
    );
  }

  Widget _buildUbicacionCard(Ubicacion u) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF0A1F17),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () async {
            // Refrescamos al volver para asegurar que los contadores son exactos
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => HuertoDetalleScreen(ubicacion: u),
              ),
            );
            _fetchUbicaciones();
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00E676).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(LucideIcons.home, color: Color(0xFF00E676), size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        u.nombre,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${u.occupiedCount} ocupados, ${u.libresCount} libres',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.5),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.white24, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
