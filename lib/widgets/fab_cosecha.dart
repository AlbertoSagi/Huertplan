import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../models/ciclo.dart';
import '../core/supabase_client_config.dart';
import '../screens/registrar_cosecha_screen.dart';

class FabRegistrarCosecha extends StatefulWidget {
  const FabRegistrarCosecha({super.key});

  @override
  State<FabRegistrarCosecha> createState() => _FabRegistrarCosechaState();
}

class _FabRegistrarCosechaState extends State<FabRegistrarCosecha> {
  void _mostrarSelectorCosecha(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return const _SelectorCosechaSheet();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 24,
      right: 24,
      child: GestureDetector(
        onTap: () => _mostrarSelectorCosecha(context),
        child: Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: const Color(0xFF00E676),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Color(0xFF00E676).withOpacity(0.3),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: const Icon(
            LucideIcons.plus,
            color: Color(0xFF010C08),
            size: 32,
          ),
        ),
      ),
    );
  }
}

class _SelectorCosechaSheet extends StatefulWidget {
  const _SelectorCosechaSheet();

  @override
  State<_SelectorCosechaSheet> createState() => _SelectorCosechaSheetState();
}

class _SelectorCosechaSheetState extends State<_SelectorCosechaSheet> {
  bool _isLoading = true;
  List<Ciclo> _ciclosActivos = [];

  @override
  void initState() {
    super.initState();
    _fetchCiclosActivos();
  }

  Future<void> _fetchCiclosActivos() async {
    try {
      final data = await SupabaseClientConfig.client
          .from('ciclos')
          .select('*, cultivos:cultivo_id(id, nombre), bancales:bancal_id(nombre)')
          .eq('estado', 'Activo');

      setState(() {
        _ciclosActivos = (data as List).map((json) => Ciclo.fromJson(json)).toList();
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error fetch ciclos activos: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: Color(0xFF0A1F17),
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        border: Border(top: BorderSide(color: Colors.white10)),
      ),
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '¿Qué vas a cosechar?',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.close, color: Colors.white70, size: 20),
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: Colors.white10, height: 1),

          // Content
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF00E676)))
                : _ciclosActivos.isEmpty
                    ? _buildEmptyState()
                    : ListView.separated(
                        padding: const EdgeInsets.all(24.0),
                        itemCount: _ciclosActivos.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 16),
                        itemBuilder: (context, index) {
                          final ciclo = _ciclosActivos[index];
                          final cultivoStr = ciclo.cultivo?.nombre ?? 'Cultivo Desconocido';
                          return _buildCicloCard(ciclo, cultivoStr);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: const [
        Icon(LucideIcons.sprout, size: 64, color: Colors.white24),
        SizedBox(height: 24),
        Text(
          'No tienes cultivos activos',
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        SizedBox(height: 8),
        Text(
          'Planta algo nuevo para registrar cosechas.',
          style: TextStyle(color: Colors.white54),
        ),
      ],
    );
  }

  Widget _buildCicloCard(Ciclo ciclo, String cultivoStr) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.pop(context);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => RegistrarCosechaScreen(cicloId: ciclo.id),
            ),
          );
        },
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF0f291f),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.05)),
          ),
          child: Row(
            children: [
              Container(
                width: 44, // Slightly smaller
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFF0A1F17),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white10),
                ),
                padding: const EdgeInsets.all(8), // Padding to shrink image
                clipBehavior: Clip.antiAlias,
                child: ciclo.cultivo?.imagenUrl != null
                    ? (ciclo.cultivo!.imagenUrl!.startsWith('http')
                        ? Image.network(ciclo.cultivo!.imagenUrl!, fit: BoxFit.contain)
                        : Image.asset(ciclo.cultivo!.localAssetPath, fit: BoxFit.contain))
                    : const Icon(LucideIcons.sprout, color: Color(0xFF00E676), size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cultivoStr,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Sembrado: ${ciclo.fechaSiembra.toLocal().toString().split(' ')[0]}',
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                      ),
                    )
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Color(0xFF00E676).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Seleccionar',
                  style: TextStyle(
                    color: Color(0xFF00E676),
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}
