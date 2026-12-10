# Índice de evidencias — Proyecto 10

| Grupo | Ubicación | Contenido | Casos |
|---|---|---|---|
| Capturas ejecución inicial (9/12) | `docs/capturas/*.png` | 13 capturas de la primera ejecución (debug) | CN-01, CN-08, CN-14 (parcial), DEF-01 |
| Capturas ejecución completa (9–10/12) | `docs/capturas/ejecucion-completa/` | 30 capturas numeradas 01–30 | CN-01–03, CN-06, CN-08–11, CN-13–15, CN-18–22, CN-24–27, SEG-01, SEG-05, DEF-02 |
| Capturas ejecución final (10/12) | `docs/capturas/ejecucion-final/` | 14 capturas con prefijo del caso | CN-04, CN-05, CN-07, CN-12, CN-16, CN-17, CN-23, CN-28–30, SEG-04 |
| Seguridad | `docs/pruebas/seguridad/SEG-0{2,3,4}_resultado.txt` | Cifrado de la base, almacenamiento seguro y respaldo, `FLAG_SECURE` | SEG-02, SEG-03, SEG-04 |
| Rendimiento | `docs/pruebas/rendimiento/` | `rnf2_mediciones.csv` (160 mediciones), `rnf2_resumen.csv`, `rnf2_datos_crudos.json`, `rnf2_grafico.png` | PERF-01–04 |
| Caja blanca | `test/caja_blanca/`, `test/support/fakes.dart` | 23 pruebas unitarias (18 caminos base + 5 límites) | CB-B01–07, CB-C01–11 |
| Registros | `docs/pruebas/logs/` | `flutter_test.log`, `lcov.info`, `rnf2_flutter_drive.log` | CB, PERF |
| Grafos McCabe | `docs/diagramas/drawio/` | `.drawio`, SVG, PNG, PDF y cálculo JSON (V(G) por tres métodos) | CB |
| Diagramas UML | `docs/diagramas/*.puml`, `docs/diagramas/renders/` | Casos de uso, clases (completo y núcleo), secuencias, actividades, despliegue, modelo de datos | — |
| Trazabilidad | `docs/trazabilidad/` | Seis matrices CSV y archivos de importación para ReqView | Todos |
| APK release | `build/app/outputs/flutter-apk/app-release.apk` | SHA-256 `BAF3C7444C83799EC88377BE6511925BEEE8005F84632123D5CAD87F029CCFC2` | SEG-04 |
