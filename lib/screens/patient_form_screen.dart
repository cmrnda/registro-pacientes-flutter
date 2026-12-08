import 'package:flutter/material.dart';
import '../models/patient.dart';
import '../services/patient_service.dart';
import '../services/validation.dart';
import '../widgets/form_fields.dart';

class PatientFormScreen extends StatefulWidget {
  const PatientFormScreen({super.key, required this.service});
  final PatientService service;
  @override
  State<PatientFormScreen> createState() => _PatientFormScreenState();
}

class _PatientFormScreenState extends State<PatientFormScreen> {
  final _ci = TextEditingController();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _phone = TextEditingController();
  DateTime? _birth;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_ci, _first, _last, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    if (_birth == null) {
      showMessage(context, 'Selecciona la fecha de nacimiento.');
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.service.registerPatient(
        Patient(
          ci: _ci.text,
          firstName: _first.text,
          lastName: _last.text,
          birthDate: _birth!,
          phone: _phone.text,
        ),
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } on AppException catch (e) {
      if (mounted) showMessage(context, e.message);
    } catch (_) {
      if (mounted) showMessage(context, 'No se pudo registrar el paciente.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Registrar paciente')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Datos del paciente',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 20),
          InputField(
            controller: _ci,
            label: 'Cédula de identidad',
            maxLength: 16,
            textCapitalization: TextCapitalization.characters,
          ),
          InputField(
            controller: _first,
            label: 'Nombres',
            maxLength: 80,
            textCapitalization: TextCapitalization.words,
          ),
          InputField(
            controller: _last,
            label: 'Apellidos',
            maxLength: 80,
            textCapitalization: TextCapitalization.words,
          ),
          DateField(
            label: 'Fecha de nacimiento',
            date: _birth,
            onChanged: (d) => setState(() => _birth = d),
          ),
          InputField(
            controller: _phone,
            label: 'Teléfono',
            keyboardType: TextInputType.phone,
            maxLength: 18,
          ),
          ActionButton(
            label: 'Guardar paciente',
            busy: _busy,
            onPressed: _save,
          ),
        ],
      ),
    ),
  );
}
