import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../core/supabase_client_config.dart';
import 'registrar_cosecha_screen.dart';

class SeleccionarCicloScreen extends StatefulWidget {
  const SeleccionarCicloScreen({super.key});

  @override
  State<SeleccionarCicloScreen> createState() => _SeleccionarCicloScreenState();
}

class _SeleccionarCicloScreenState extends State<SeleccionarCicloScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _ciclosActivos = [];

  @override
  void initState() {
    super.initState();
    _fetchCiclosActivos();
  }

  Future<void> _fetchCiclosActivos() async {
    try {
      final response = await SupabaseClientConfig.client
          .from('ciclos')
          .select('id, fecha_siembra, estado, cultivos:cultivo_id(nombre), bancales:bancal_id(nombre)')
          .eq('estado', 'Activo');

      if (mounted) {
        setState(() {
          _ciclosActivos = List<Map<String, dynamic>>.from(response);
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetch ciclos activos: $e');
      if (mounted) setState(() => _isLoading = false);
    }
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
        title: const Text(
          '¿Qué vas a cosechar hoy?',
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF00E676)))
          : _ciclosActivos.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  itemCount: _ciclosActivos.length,
                  itemBuilder: (context, index) {
                    final ciclo = _ciclosActivos[index];
                    final cultivoNombre = ciclo['cultivos']?['nombre'] ?? 'Cultivo';
                    final bancalNombre = ciclo['bancales']?['nombre'] ?? 'Bancal';
                    
                    return _buildCicloItem(ciclo['id'], cultivoNombre, bancalNombre);
                  },
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(LucideIcons.leaf, color: Colors.white10, size: 64),
          const SizedBox(height: 16),
          const Text(
            'No hay cultivos activos para cosechar.',
            style: TextStyle(color: Colors.white38, fontSize: 14),
          ),
          const SizedBox(height: 8),
          const Text(
            '¡Planta algo nuevo para empezar!',
            style: TextStyle(color: Colors.white24, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildCicloItem(int id, String cultivo, String bancal) {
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
            final changed = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => RegistrarCosechaScreen(cicloId: id),
              ),
            );
            if (changed == true) {
              _fetchCiclosActivos();
            }
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00E676).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(LucideIcons.shoppingBag, color: Color(0xFF00E676), size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cultivo,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'En $bancal',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.5),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.white24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
