import 'package:flutter/material.dart';
import '../models/patient.dart';
import '../services/consultation_service.dart';
import '../services/validation.dart';
import '../widgets/form_fields.dart';

class ConsultationFormScreen extends StatefulWidget {
  const ConsultationFormScreen({
    super.key,
    required this.patient,
    required this.service,
  });
  final Patient patient;
  final ConsultationService service;
  @override
  State<ConsultationFormScreen> createState() => _ConsultationFormScreenState();
}

class _ConsultationFormScreenState extends State<ConsultationFormScreen> {
  final _reason = TextEditingController();
  final _diagnosis = TextEditingController();
  final _treatment = TextEditingController();
  DateTime _date = DateTime.now();
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_reason, _diagnosis, _treatment]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.service.registerConsultation(
        patientId: widget.patient.id!,
        date: _date,
        reason: _reason.text,
        diagnosis: _diagnosis.text,
        treatment: _treatment.text,
      );
      if (mounted) Navigator.pop(context, true);
    } on AppException catch (e) {
      if (mounted) showMessage(context, e.message);
    } catch (_) {
      if (mounted) showMessage(context, 'No se pudo guardar la consulta.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Registrar consulta')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.person_outline),
              title: Text(widget.patient.fullName),
              subtitle: Text('CI: ${widget.patient.ci}'),
            ),
          ),
          const SizedBox(height: 20),
          DateField(
            label: 'Fecha de consulta',
            date: _date,
            onChanged: (d) => setState(() => _date = d),
          ),
          InputField(
            controller: _reason,
            label: 'Motivo de consulta',
            lines: 3,
            maxLength: 500,
          ),
          InputField(
            controller: _diagnosis,
            label: 'Diagnóstico',
            lines: 3,
            maxLength: 1000,
          ),
          InputField(
            controller: _treatment,
            label: 'Tratamiento',
            lines: 3,
            maxLength: 1000,
          ),
          ActionButton(
            label: 'Guardar consulta',
            busy: _busy,
            onPressed: _save,
          ),
        ],
      ),
    ),
  );
}
