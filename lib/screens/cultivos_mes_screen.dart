import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../core/supabase_client_config.dart';
import '../models/cultivo.dart';
import 'cultivo_detail_screen.dart';

class CultivosMesScreen extends StatefulWidget {
  final int mesActual;

  const CultivosMesScreen({super.key, required this.mesActual});

  @override
  State<CultivosMesScreen> createState() => _CultivosMesScreenState();
}

class _CultivosMesScreenState extends State<CultivosMesScreen> {
  bool _isLoading = true;
  List<Cultivo> _allCultivos = [];
  List<Cultivo> _filteredCultivos = [];
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _fetchTodosCultivos();
  }

  Future<void> _fetchTodosCultivos() async {
    try {
      final data = await SupabaseClientConfig.client.from('cultivos').select().order('nombre', ascending: true);
      setState(() {
        _allCultivos = (data as List).map((json) => Cultivo.fromJson(json)).toList();
        _applyFilters();
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error obteniendo catalogo de cultivos: $e');
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  void _applyFilters() {
    final query = _searchQuery.trim().toLowerCase();
    setState(() {
      _filteredCultivos = _allCultivos.where((c) => c.nombre.toLowerCase().contains(query)).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF010C08),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildSearchBar(),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFF00E676)))
                  : _filteredCultivos.isEmpty
                      ? _buildEmptyState()
                      : GridView.builder(
                          padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.86,
                          ),
                          itemCount: _filteredCultivos.length,
                          itemBuilder: (context, index) => _buildGridCard(context, _filteredCultivos[index]),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'Catalogo',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'Gestiona tu huerta inteligente',
                style: TextStyle(color: Colors.white54, fontSize: 13),
              ),
            ],
          ),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF0A1F17),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withOpacity(0.05)),
              ),
              child: const Icon(LucideIcons.user, color: Color(0xFF00E676), size: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8),
      child: TextField(
        onChanged: (value) {
          _searchQuery = value;
          _applyFilters();
        },
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: 'Buscar cultivo (ej: Tomate)...',
          hintStyle: const TextStyle(color: Colors.white24, fontSize: 14),
          prefixIcon: const Icon(LucideIcons.search, color: Colors.white24, size: 20),
          filled: true,
          fillColor: const Color(0xFF0A1F17),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          Icon(LucideIcons.searchX, size: 64, color: Colors.white12),
          SizedBox(height: 16),
          Text(
            'No se encontraron cultivos',
            style: TextStyle(color: Colors.white54, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildGridCard(BuildContext context, Cultivo cultivo) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => CultivoDetailScreen(cultivo: cultivo)),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF0A1F17),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.05)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 96,
                margin: const EdgeInsets.fromLTRB(10, 10, 10, 6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.02),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: (cultivo.imagenUrl != null && cultivo.imagenUrl!.startsWith('http'))
                      ? Image.network(cultivo.imagenUrl!, fit: BoxFit.contain)
                      : Image.asset(cultivo.localAssetPath, fit: BoxFit.contain),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cultivo.nombre,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      cultivo.familia ?? 'Sin familia',
                      style: const TextStyle(color: Colors.white38, fontSize: 11),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Row(children: _buildRiegoDrops(cultivo.riego)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildRiegoDrops(String? riego) {
    final drops = _riegoDrops(riego);
    return List<Widget>.generate(3, (index) {
      final active = index < drops;
      return Padding(
        padding: EdgeInsets.only(right: index == 2 ? 0 : 2),
        child: Icon(
          LucideIcons.droplets,
          color: active ? const Color(0xFF00E676) : Colors.white24,
          size: 12,
        ),
      );
    });
  }

  int _riegoDrops(String? riego) {
    final key = (riego ?? '').trim().toLowerCase();
    if (key.isEmpty) return 2;
    if (key.contains('alto') || key.contains('frecuente')) return 3;
    if (key.contains('medio') || key.contains('moderado') || key.contains('regular')) return 2;
    if (key.contains('bajo') || key.contains('escaso')) return 1;
    return 2;
  }
}
