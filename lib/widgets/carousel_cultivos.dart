import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../models/cultivo.dart';
import '../core/supabase_client_config.dart';
import '../screens/cultivos_mes_screen.dart';
import '../screens/cultivo_detail_screen.dart';

class CarouselCultivos extends StatefulWidget {
  const CarouselCultivos({super.key});

  @override
  State<CarouselCultivos> createState() => _CarouselCultivosState();
}

class _CarouselCultivosState extends State<CarouselCultivos> {
  bool _isLoading = true;
  List<Cultivo> _cultivos = [];

  @override
  void initState() {
    super.initState();
    _fetchRecomendaciones();
  }

  Future<void> _fetchRecomendaciones() async {
    try {
      final mesActual = DateTime.now().month;

      final response = await SupabaseClientConfig.client
          .from('cultivos')
          .select()
          .contains('meses_siembra', [mesActual])
          .limit(10);

      final data = response as List;

      if (mounted) {
        setState(() {
          _cultivos = data.map((item) {
            try {
              return Cultivo.fromJson(item as Map<String, dynamic>);
            } catch (e) {
              return null;
            }
          }).whereType<Cultivo>().toList();
          
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error obteniendo cultivos de Supabase: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const SizedBox(
        height: 124,
        child: Center(child: CircularProgressIndicator(color: Color(0xFF00E676))),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    '¿Qué sembramos hoy?',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Recomendaciones para este mes',
                    style: TextStyle(
                      color: Colors.white54,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: () {
                  final mesActual = DateTime.now().month;
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CultivosMesScreen(mesActual: mesActual),
                    ),
                  );
                },
                child: Row(
                  children: const [
                    Text(
                      'Ver todos',
                      style: TextStyle(
                        color: Color(0xFF00E676),
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Icon(Icons.chevron_right, size: 16, color: Color(0xFF00E676)),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (_cultivos.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.0, vertical: 16),
            child: Text(
              'No hay recomendaciones de siembra para este mes.',
              style: TextStyle(color: Colors.white54, fontStyle: FontStyle.italic, fontSize: 12),
            ),
          )
        else
          SizedBox(
            height: 106,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              scrollDirection: Axis.horizontal,
              itemCount: _cultivos.length,
              separatorBuilder: (context, index) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final cultivo = _cultivos[index];
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => CultivoDetailScreen(cultivo: cultivo),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 95, // Narrower card
                      decoration: BoxDecoration(
                        color: const Color(0xFF0A1F17),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white.withOpacity(0.05)),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: _buildImagenCultivo(cultivo),
                          ),
                          // Overlay to make text readable
                          Positioned.fill(
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    Colors.black.withOpacity(0.7),
                                  ],
                                  stops: const [0.5, 1.0],
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 6,
                            left: 8,
                            right: 8,
                            child: Text(
                              cultivo.nombre,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 11, // Smaller font
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildImagenCultivo(Cultivo cultivo) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 20),
      child: Center(
        child: (cultivo.imagenUrl != null && cultivo.imagenUrl!.startsWith('http'))
            ? Image.network(
                cultivo.imagenUrl!,
                fit: BoxFit.contain,
                errorBuilder: (c, e, s) => _buildPlaceholder(),
              )
            : Image.asset(
                cultivo.localAssetPath,
                fit: BoxFit.contain,
                errorBuilder: (c, e, s) => _buildPlaceholder(),
              ),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      color: const Color(0xFF010C08),
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Color(0xFF00E676).withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: const Icon(LucideIcons.leaf, color: Color(0xFF00E676), size: 24),
        ),
      ),
    );
  }
}
