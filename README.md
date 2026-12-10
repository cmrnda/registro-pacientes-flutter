# Registro de pacientes — Flutter

Proyecto final de Ingeniería III de la carrera de Informática de la UMSA (Proyecto 10).

Aplicación Android sin backend que implementa RF1–RF4 (registrar paciente, buscar paciente, registrar consulta médica, consultar historial) con acceso local por contraseña y base SQLCipher cifrada (RNF1).

- [Documentación técnica y académica](Documentacion_Proyecto_10.md)
- [Diagramas UML (PlantUML) y grafos de McCabe](docs/diagramas/)
- [Matrices de trazabilidad (CSV)](docs/trazabilidad/)
- [Evidencias de ejecución en Android](docs/capturas/)

## Compilar

```powershell
flutter pub get
flutter analyze
flutter build apk --release
```

Usa solo datos ficticios. El software es académico y no está validado para datos clínicos reales.
