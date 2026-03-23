import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../core/supabase_client_config.dart';

class RegistrarCosechaScreen extends StatefulWidget {
  final int? cicloId;

  const RegistrarCosechaScreen({super.key, this.cicloId});

  @override
  State<RegistrarCosechaScreen> createState() => _RegistrarCosechaScreenState();
}

class _RegistrarCosechaScreenState extends State<RegistrarCosechaScreen> {
  final _formKey = GlobalKey<FormState>();
  final _pesoController = TextEditingController();
  final _unidadesController = TextEditingController();
  final _obsController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;
  bool _hasChanges = false;
  int? _editingId;
  DateTime _fechaCosecha = DateTime.now();

  String _cultivoNombre = 'Cultivo';
  String _bancalNombre = 'Bancal';
  List<Map<String, dynamic>> _cosechas = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _pesoController.dispose();
    _unidadesController.dispose();
    _obsController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final cicloId = widget.cicloId;
    if (cicloId == null) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      final cicloRes = await SupabaseClientConfig.client
          .from('ciclos')
          .select('id, estado, cultivos:cultivo_id(nombre), bancales:bancal_id(nombre)')
          .eq('id', cicloId)
          .maybeSingle();

      final cosechasRes = await SupabaseClientConfig.client
          .from('cosechas')
          .select('id, fecha_cosecha, peso_kg, unidades, observaciones')
          .eq('ciclo_id', cicloId)
          .order('fecha_cosecha', ascending: false);

      if (!mounted) return;
      setState(() {
        _cultivoNombre = cicloRes?['cultivos']?['nombre']?.toString() ?? 'Cultivo';
        _bancalNombre = cicloRes?['bancales']?['nombre']?.toString() ?? 'Bancal';
        _cosechas = (cosechasRes as List).whereType<Map<String, dynamic>>().toList();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error cargando cosechas: $e'), backgroundColor: Colors.redAccent),
      );
    }
  }

  Future<void> _guardarCosecha() async {
    if (!_formKey.currentState!.validate()) return;
    final cicloId = widget.cicloId;
    if (cicloId == null) return;

    final peso = double.tryParse(_pesoController.text.trim().replaceAll(',', '.')) ?? 0;
    final unidadesTxt = _unidadesController.text.trim();
    final unidades = unidadesTxt.isEmpty ? null : int.tryParse(unidadesTxt);

    if (peso <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('El peso debe ser mayor que 0.'), backgroundColor: Colors.orangeAccent),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final payload = {
        'ciclo_id': cicloId,
        'fecha_cosecha': _toIsoDate(_fechaCosecha),
        'peso_kg': peso,
        'unidades': unidades,
        'observaciones': _obsController.text.trim().isEmpty ? null : _obsController.text.trim(),
      };

      if (_editingId == null) {
        await SupabaseClientConfig.client.from('cosechas').insert(payload);
      } else {
        await SupabaseClientConfig.client.from('cosechas').update(payload).eq('id', _editingId!);
      }

      await _loadData();
      _resetForm();
      _hasChanges = true;

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_editingId == null ? 'Cosecha registrada.' : 'Cosecha actualizada.'),
          backgroundColor: const Color(0xFF00E676),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error guardando cosecha: $e'), backgroundColor: Colors.redAccent),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _startEdit(Map<String, dynamic> row) {
    final fecha = DateTime.tryParse(row['fecha_cosecha']?.toString() ?? '');
    setState(() {
      _editingId = row['id'] as int?;
      _fechaCosecha = fecha ?? DateTime.now();
      _pesoController.text = (row['peso_kg'] ?? '').toString();
      _unidadesController.text = row['unidades'] == null ? '' : row['unidades'].toString();
      _obsController.text = row['observaciones']?.toString() ?? '';
    });
  }

  Future<void> _deleteCosecha(int id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0A1F17),
        title: const Text('Eliminar cosecha', style: TextStyle(color: Colors.white)),
        content: const Text('Esta accion no se puede deshacer.', style: TextStyle(color: Colors.white70)),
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

    if (ok != true) return;
    try {
      await SupabaseClientConfig.client.from('cosechas').delete().eq('id', id);
      await _loadData();
      _hasChanges = true;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cosecha eliminada.'), backgroundColor: Color(0xFF00E676)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error eliminando cosecha: $e'), backgroundColor: Colors.redAccent),
      );
    }
  }

  void _resetForm() {
    setState(() {
      _editingId = null;
      _fechaCosecha = DateTime.now();
      _pesoController.clear();
      _unidadesController.clear();
      _obsController.clear();
    });
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _fechaCosecha,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime.now(),
    );
    if (selected != null) {
      setState(() => _fechaCosecha = selected);
    }
  }

  String _toIsoDate(DateTime d) {
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF010C08),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context, _hasChanges),
        ),
        title: const Text('Registrar Cosecha', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF010C08),
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF00E676)))
          : ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A1F17),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white.withOpacity(0.05)),
                  ),
                  child: Row(
                    children: [
                      const Icon(LucideIcons.sprout, color: Color(0xFF00E676), size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '$_cultivoNombre · $_bancalNombre',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Form(
                  key: _formKey,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0A1F17),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white.withOpacity(0.05)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _editingId == null ? 'Nueva cosecha' : 'Editar cosecha',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        InkWell(
                          onTap: _pickDate,
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Fecha',
                              labelStyle: TextStyle(color: Colors.white54),
                            ),
                            child: Text(
                              _toIsoDate(_fechaCosecha),
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _pesoController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            labelText: 'Peso (kg)',
                            labelStyle: TextStyle(color: Colors.white54),
                          ),
                          validator: (v) {
                            final n = double.tryParse((v ?? '').trim().replaceAll(',', '.'));
                            if (n == null || n <= 0) return 'Introduce un peso valido';
                            return null;
                          },
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _unidadesController,
                          keyboardType: TextInputType.number,
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            labelText: 'Unidades (opcional)',
                            labelStyle: TextStyle(color: Colors.white54),
                          ),
                          validator: (v) {
                            final txt = (v ?? '').trim();
                            if (txt.isEmpty) return null;
                            final n = int.tryParse(txt);
                            if (n == null || n < 0) return 'Introduce un entero >= 0';
                            return null;
                          },
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _obsController,
                          maxLines: 2,
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            labelText: 'Observaciones (opcional)',
                            labelStyle: TextStyle(color: Colors.white54),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                onPressed: _isSaving ? null : _guardarCosecha,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF00E676),
                                  foregroundColor: const Color(0xFF010C08),
                                ),
                                child: Text(_editingId == null ? 'Guardar' : 'Actualizar'),
                              ),
                            ),
                            if (_editingId != null) ...[
                              const SizedBox(width: 10),
                              TextButton(
                                onPressed: _isSaving ? null : _resetForm,
                                child: const Text('Cancelar'),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Historial de cosechas',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                if (_cosechas.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0A1F17),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white.withOpacity(0.05)),
                    ),
                    child: const Text('Sin cosechas registradas.', style: TextStyle(color: Colors.white54)),
                  )
                else
                  ..._cosechas.map((row) {
                    final id = row['id'] as int?;
                    final fecha = row['fecha_cosecha']?.toString() ?? '';
                    final peso = row['peso_kg']?.toString() ?? '0';
                    final unidades = row['unidades']?.toString();
                    final obs = row['observaciones']?.toString();
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0A1F17),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white.withOpacity(0.05)),
                      ),
                      child: ListTile(
                        title: Text('$peso kg', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        subtitle: Text(
                          '${fecha.isEmpty ? '' : fecha}${unidades == null ? '' : ' · $unidades uds'}${(obs == null || obs.isEmpty) ? '' : ' · $obs'}',
                          style: const TextStyle(color: Colors.white54, fontSize: 12),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(LucideIcons.pencil, color: Colors.white70, size: 18),
                              onPressed: () => _startEdit(row),
                            ),
                            IconButton(
                              icon: const Icon(LucideIcons.trash2, color: Color(0xFFFF5252), size: 18),
                              onPressed: id == null ? null : () => _deleteCosecha(id),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
    );
  }
}
