# Guion de defensa (10–12 min)

1. **Portada (0:30).** Presentar equipo, materia y objetivo del sistema.
2. **Requerimientos y casos de uso (1:00).** RF1–RF4, RNF1–RNF2; un actor, CU-02 incluido en CU-03 y CU-04.
3. **Arquitectura (1:00).** Capas pantalla → servicio → repositorio → SQLCipher; AppException para validaciones.
4. **Trazabilidad (1:00).** Cada requerimiento llega a clase, método y prueba; matrices en CSV/XLSX/PDF.
5. **McCabe (2:00).** searchPatients V(G)=7; registerConsultation V(G)=11; tres métodos coinciden; 18/18 caminos PASS.
6. **Caja negra y seguridad (1:30).** 30/30 CN PASS; SEG-02 base ilegible sin clave; SEG-04 captura bloqueada.
7. **Rendimiento (1:00).** 20 repeticiones, peor caso 142 ms frente a 2.000 ms.
8. **Defectos (0:45).** DEF-01 corregido; DEF-02 abierto y justificado.
9. **Demostración en vivo (3:00).** Seguir `10_Guia_Demostracion`.
10. **Conclusiones (0:30).** Limitaciones declaradas.

# Preguntas probables y respuestas

- **¿Por qué V(G)=11 y no otro valor?** Cada condición de `||` se cuenta como decisión y el `try/catch` como bifurcación; con otras convenciones se obtienen 10 u 8, como se explica en el informe (7.1).
- **¿Cómo se protege la contraseña?** No se guarda; se almacena sal y verificador PBKDF2-HMAC-SHA256 (100.000 iteraciones) en FlutterSecureStorage; la clave de la base se libera solo tras verificar.
- **¿Qué pasa si roban el archivo de la base?** Está cifrado con SQLCipher; SEG-02 mostró que no tiene cabecera SQLite ni texto legible.
- **¿Por qué las capturas muestran la app si hay FLAG_SECURE?** Se tomaron con la compilación debug; en release la bandera está activa (SEG-04).
- **¿Cómo midieron RNF2?** Prueba instrumentada en el dispositivo con 1.020 pacientes y 5.020 consultas, 20 repeticiones, desde la pulsación hasta el resultado visible.
- **¿Por qué no corrigieron DEF-02?** Ningún criterio de aceptación exige ignorar tildes; corregirlo cambiaría el código analizado con McCabe. Queda propuesto normalizar los nombres.
- **¿Qué falta?** Verificación manual del proyecto ReqView, grabación de pantalla (no disponible en el equipo) y límite de intentos de acceso.
