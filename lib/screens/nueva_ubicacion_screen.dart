import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../core/supabase_client_config.dart';

class NuevaUbicacionScreen extends StatefulWidget {
  const NuevaUbicacionScreen({super.key});

  @override
  State<NuevaUbicacionScreen> createState() => _NuevaUbicacionScreenState();
}

class _NuevaUbicacionScreenState extends State<NuevaUbicacionScreen> {
  static const List<String> _zonasClimaticas = <String>[
    'Mediterráneo',
    'Continental',
    'Atlántico',
    'Subtropical',
  ];

  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _latitudController = TextEditingController();
  final _longitudController = TextEditingController();
  String? _selectedZonaClimatica;
  bool _isSaving = false;

  @override
  void dispose() {
    _nombreController.dispose();
    _latitudController.dispose();
    _longitudController.dispose();
    super.dispose();
  }

  Future<void> _saveUbicacion() async {
    if (!_formKey.currentState!.validate()) return;

    final nombre = _nombreController.text.trim();
    final zonaClimatica = _selectedZonaClimatica;
    final latitudText = _latitudController.text.trim();
    final longitudText = _longitudController.text.trim();

    if (zonaClimatica == null || zonaClimatica.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Debes seleccionar una zona climatica.'),
          backgroundColor: Colors.orangeAccent,
        ),
      );
      return;
    }

    if (latitudText.isEmpty != longitudText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Debes introducir latitud y longitud juntas.'),
          backgroundColor: Colors.orangeAccent,
        ),
      );
      return;
    }

    final latitud = latitudText.isEmpty ? null : _parseCoordinate(latitudText);
    final longitud = longitudText.isEmpty ? null : _parseCoordinate(longitudText);

    setState(() => _isSaving = true);

    final payload = <String, dynamic>{
      'nombre': nombre,
      'zona_climatica': zonaClimatica,
      'latitud': latitud,
      'longitud': longitud,
    };

    try {
      await SupabaseClientConfig.client.from('ubicaciones').insert(payload);

      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Espacio creado con exito.'), backgroundColor: Color(0xFF00E676)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar: $e'), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nuevo Espacio', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF010C08),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24.0),
          children: [
            const Text(
              'Como se llama tu nuevo huerto?',
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nombreController,
              autofocus: true,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDecoration('Ej: Huerto Terraza, Mi Parcela...', LucideIcons.mapPin),
              validator: (value) => value == null || value.trim().isEmpty ? 'Por favor introduce un nombre' : null,
            ),
            const SizedBox(height: 32),
            const Text(
              'Zona climatica',
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _selectedZonaClimatica,
              items: _zonasClimaticas
                  .map(
                    (zona) => DropdownMenuItem<String>(
                      value: zona,
                      child: Text(zona, style: const TextStyle(color: Colors.white)),
                    ),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _selectedZonaClimatica = value),
              validator: (value) => value == null || value.isEmpty ? 'Selecciona una zona climatica' : null,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              iconEnabledColor: Colors.white54,
              dropdownColor: const Color(0xFF0A1F17),
              decoration: _inputDecoration('Selecciona una zona', LucideIcons.cloudSun),
            ),
            const SizedBox(height: 24),
            const Text(
              'Localizacion (opcional)',
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _latitudController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                    style: const TextStyle(color: Colors.white),
                    decoration: _inputDecoration('Latitud', LucideIcons.navigation),
                    validator: _validateLatitude,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _longitudController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                    style: const TextStyle(color: Colors.white),
                    decoration: _inputDecoration('Longitud', LucideIcons.compass),
                    validator: _validateLongitude,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Tip: puedes usar coma o punto decimal. Si rellenas una coordenada, debes rellenar la otra.',
              style: TextStyle(color: Colors.white.withOpacity(0.45), fontSize: 11),
            ),
            const SizedBox(height: 48),
            ElevatedButton(
              onPressed: _isSaving ? null : _saveUbicacion,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00E676),
                foregroundColor: const Color(0xFF010C08),
                padding: const EdgeInsets.symmetric(vertical: 18),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 0,
              ),
              child: _isSaving
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF010C08)))
                  : const Text('Crear Espacio', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white24),
      prefixIcon: Icon(icon, color: Colors.white54, size: 20),
      filled: true,
      fillColor: const Color(0xFF0A1F17),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFF00E676), width: 1),
      ),
    );
  }

  String? _validateLatitude(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final lat = _parseCoordinate(text);
    if (lat == null) return 'Formato invalido';
    if (lat < -90 || lat > 90) return 'Rango: -90 a 90';
    return null;
  }

  String? _validateLongitude(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final lon = _parseCoordinate(text);
    if (lon == null) return 'Formato invalido';
    if (lon < -180 || lon > 180) return 'Rango: -180 a 180';
    return null;
  }

  double? _parseCoordinate(String input) {
    return double.tryParse(input.replaceAll(',', '.'));
  }
}
