import 'package:flutter/material.dart';
import '../models/patient.dart';
import '../services/patient_service.dart';
import '../services/validation.dart';
import '../widgets/form_fields.dart';

enum SearchPurpose { view, consultation, history }

class PatientSearchScreen extends StatefulWidget {
  const PatientSearchScreen({
    super.key,
    required this.service,
    required this.purpose,
  });
  final PatientService service;
  final SearchPurpose purpose;
  @override
  State<PatientSearchScreen> createState() => _PatientSearchScreenState();
}

class _PatientSearchScreenState extends State<PatientSearchScreen> {
  final _query = TextEditingController();
  List<Patient> _results = [];
  bool _busy = false, _searched = false;
  String? _error;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
      _searched = false;
      _results = [];
    });
    try {
      final results = await widget.service.searchPatients(_query.text);
      if (mounted)
        setState(() {
          _results = results;
          _searched = true;
        });
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'No se pudo completar la búsqueda.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _select(Patient patient) {
    if (widget.purpose != SearchPurpose.view) {
      Navigator.pop(context, patient);
      return;
    }
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(patient.fullName),
        content: Text(
          'CI: ${patient.ci}\nNacimiento: ${dateLabel(patient.birthDate)}\nTeléfono: ${patient.phone}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selecting = widget.purpose != SearchPurpose.view;
    return Scaffold(
      appBar: AppBar(
        title: Text(selecting ? 'Seleccionar paciente' : 'Buscar paciente'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (selecting)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        widget.purpose == SearchPurpose.consultation
                            ? 'Busca al paciente de la consulta.'
                            : 'Busca al paciente cuyo historial deseas consultar.',
                      ),
                    ),
                  TextField(
                    controller: _query,
                    maxLength: 80,
                    onSubmitted: (_) => _search(),
                    textInputAction: TextInputAction.search,
                    decoration: const InputDecoration(
                      labelText: 'Cédula, nombre o apellido',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ActionButton(
                    label: 'Buscar',
                    busy: _busy,
                    onPressed: _search,
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: _results.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          _busy
                              ? 'Buscando…'
                              : _searched
                              ? 'No se encontraron pacientes.'
                              : 'Ingresa un criterio de búsqueda.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      itemCount: _results.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final p = _results[i];
                        return Card(
                          child: ListTile(
                            leading: const CircleAvatar(
                              child: Icon(Icons.person_outline),
                            ),
                            title: Text(
                              p.fullName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text('CI: ${p.ci}'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => _select(p),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
