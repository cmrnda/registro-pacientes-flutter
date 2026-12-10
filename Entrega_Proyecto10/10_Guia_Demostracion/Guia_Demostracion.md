# Guía de demostración (5–7 minutos)

**Datos de demostración (ficticios):** contraseña de acceso `DemoUMSA2026` (solo para la demostración; no reutilizar).
Pacientes: A — CI 7654321, María Fernanda Quispe Mamani, 2000-01-01, 70000001 · B — CI 1234567, Juan Carlos Pérez Rojas, 1999-05-10, 70000002.

## Preparación (antes de la defensa)
1. Instalar `12_Software/app-release.apk` (`adb install -r app-release.apk`). Si el equipo conserva datos de pruebas de rendimiento, limpiarlos desde *Ajustes › Aplicaciones › Registro de pacientes › Almacenamiento › Borrar datos*.
2. Abrir la app, configurar la contraseña de demostración y registrar a los pacientes A y B.
3. Registrar una consulta para A con fecha anterior (p. ej. 10/11/2026) para mostrar el orden del historial.

## Guion de ejecución
| Paso | Acción | Qué se muestra | Req. |
|---|---|---|---|
| 1 | Abrir la app e ingresar la contraseña; luego una contraseña incorrecta | Acceso y «Contraseña incorrecta.» | RNF1 |
| 2 | Registrar un paciente nuevo; repetir la misma CI | Registro y rechazo por CI duplicada | RF1 |
| 3 | Buscar `7654321` y luego `Quispe` | Búsqueda exacta y parcial | RF2 |
| 4 | Registrar consulta a A con fecha de hoy | Confirmación | RF3 |
| 5 | Consultar historial de A | Consultas de la más reciente a la más antigua | RF4 |
| 6 | Pulsar Inicio y volver; intentar captura de pantalla | Sesión bloqueada; captura impedida (release) | RNF1 |
| 7 | Mostrar `08_Rendimiento/rnf2_grafico.png` | Tiempos < 2 s | RNF2 |
