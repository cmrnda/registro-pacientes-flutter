import 'package:flutter/material.dart';
import '../models/patient.dart';
import '../services/patient_service.dart';
import '../services/consultation_service.dart';
import '../widgets/form_fields.dart';
import 'patient_form_screen.dart';
import 'patient_search_screen.dart';
import 'consultation_form_screen.dart';
import 'history_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.patients,
    required this.consultations,
    required this.onLogout,
  });
  final PatientService patients;
  final ConsultationService consultations;
  final Future<void> Function() onLogout;

  Future<void> _registerPatient(BuildContext context) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PatientFormScreen(service: patients)),
    );
    if (saved == true && context.mounted)
      showMessage(context, 'Paciente registrado correctamente.');
  }

  Future<void> _search(BuildContext context, SearchPurpose purpose) async {
    final patient = await Navigator.push<Patient>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            PatientSearchScreen(service: patients, purpose: purpose),
      ),
    );
    if (patient == null || !context.mounted) return;
    if (purpose == SearchPurpose.consultation) {
      final saved = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) =>
              ConsultationFormScreen(patient: patient, service: consultations),
        ),
      );
      if (saved == true && context.mounted)
        showMessage(context, 'Consulta registrada correctamente.');
    } else if (purpose == SearchPurpose.history) {
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) =>
              HistoryScreen(patient: patient, service: consultations),
        ),
      );
    }
  }

  Widget _option(
    BuildContext context,
    IconData icon,
    String title,
    String description,
    VoidCallback tap,
  ) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      leading: CircleAvatar(
        radius: 25,
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        child: Icon(
          icon,
          color: Theme.of(context).colorScheme.onPrimaryContainer,
        ),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(description),
      trailing: const Icon(Icons.chevron_right),
      onTap: tap,
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Registro de pacientes'),
      actions: [
        IconButton(
          tooltip: 'Cerrar sesión',
          icon: const Icon(Icons.logout),
          onPressed: () async {
            try {
              await onLogout();
            } catch (_) {
              if (context.mounted)
                showMessage(context, 'No se pudo cerrar el acceso.');
            }
          },
        ),
      ],
    ),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Menú principal',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text('Selecciona una operación.'),
          const SizedBox(height: 24),
          _option(
            context,
            Icons.person_add_alt_1,
            'Registrar paciente',
            'Agregar los datos de un paciente',
            () => _registerPatient(context),
          ),
          _option(
            context,
            Icons.person_search_outlined,
            'Buscar paciente',
            'Buscar por cédula o nombre',
            () => _search(context, SearchPurpose.view),
          ),
          _option(
            context,
            Icons.medical_services_outlined,
            'Registrar consulta médica',
            'Guardar los datos de una consulta',
            () => _search(context, SearchPurpose.consultation),
          ),
          _option(
            context,
            Icons.history,
            'Consultar historial',
            'Ver las consultas de un paciente',
            () => _search(context, SearchPurpose.history),
          ),
        ],
      ),
    ),
  );
}
