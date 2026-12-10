# Resumen de resultados — Proyecto 10 (10/12/2026)

| Tipo | Diseñados | PASS | NO PASS | BLOQUEADO | NO EJECUTADO |
|---|---:|---:|---:|---:|---:|
| Caja negra (CN-01–30) | 30 | 30 | 0 | 0 | 0 |
| Seguridad (SEG-01–05) | 5 | 5 | 0 | 0 | 0 |
| Rendimiento (PERF-01–04) | 4 | 4 | 0 | 0 | 0 |
| Caja blanca (CB-B01–07, CB-C01–11) | 18 | 18 | 0 | 0 | 0 |
| **Total** | **57** | **57** | **0** | **0** | **0** |

Pruebas unitarias adicionales de valor límite: 5 (23/23 PASS en `flutter test`).

| Módulo | N | E | P | R | V(G) | Caminos | Cobertura de líneas |
|---|---:|---:|---:|---:|---:|---:|---:|
| PatientService.searchPatients | 16 | 21 | 6 | 7 | 7 | 7/7 | 10/10 (100 %) |
| ConsultationService.registerConsultation | 20 | 29 | 10 | 11 | 11 | 11/11 | 16/16 (100 %) |

| RNF2 (interfaz, 20 rep.) | Mín | Máx | Promedio | Mediana | P95 | Estado |
|---|---:|---:|---:|---:|---:|---|
| PERF-01 Registrar paciente | 69,5 | 135,8 | 95,9 | 91,1 | 118,7 | PASS |
| PERF-02 Buscar paciente | 38,2 | 132,5 | 78,9 | 79,6 | 119,4 | PASS |
| PERF-03 Registrar consulta | 80,5 | 119,4 | 96,4 | 93,4 | 119,1 | PASS |
| PERF-04 Consultar historial | 64,6 | 142,1 | 118,7 | 118,3 | 137,1 | PASS |

Defectos: DEF-01 crítico corregido; DEF-02 menor abierto (búsqueda sensible a tildes, limitación de usabilidad).
Limitaciones: grabación de pantalla no verificable (el equipo no tiene `screenrecord`); un único dispositivo; RNF2 medido en modo profile.
