import 'package:flutter/material.dart';
import '../models/patient.dart';
import '../models/medical_consultation.dart';
import '../services/consultation_service.dart';
import '../services/validation.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    required this.patient,
    required this.service,
  });
  final Patient patient;
  final ConsultationService service;
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late Future<List<MedicalConsultation>> _history;
  @override
  void initState() {
    super.initState();
    _history = widget.service.getPatientHistory(widget.patient.id!);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Historial médico')),
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Card(
              child: ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(widget.patient.fullName),
                subtitle: Text('CI: ${widget.patient.ci}'),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<MedicalConsultation>>(
              future: _history,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done)
                  return const Center(child: CircularProgressIndicator());
                if (snapshot.hasError)
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('No se pudo consultar el historial.'),
                        TextButton(
                          onPressed: () => setState(
                            () => _history = widget.service.getPatientHistory(
                              widget.patient.id!,
                            ),
                          ),
                          child: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  );
                final items = snapshot.data ?? [];
                if (items.isEmpty)
                  return const Center(
                    child: Text('No hay consultas registradas.'),
                  );
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final c = items[i];
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              dateLabel(c.date),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const Divider(),
                            const Text(
                              'Motivo',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Text(c.reason),
                            const SizedBox(height: 8),
                            const Text(
                              'Diagnóstico',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Text(c.diagnosis),
                            const SizedBox(height: 8),
                            const Text(
                              'Tratamiento',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Text(c.treatment),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}
