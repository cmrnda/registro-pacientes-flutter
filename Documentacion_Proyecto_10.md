# PROYECTO 10 — SISTEMA DE REGISTRO DE PACIENTES

**Universidad Mayor de San Andrés — Carrera de Informática**

**Asignatura:** Ingeniería III

**Tema:** Aseguramiento de calidad de software (QSA)

**Plataforma:** Android — Flutter / Dart

**Versión del software analizado:** 1.0.0+1, rama `main` — commit `446cbe6` más la corrección `fix: open encrypted database on Android` (sección 12)

**Repositorio:** <https://github.com/cmrnda/registro-pacientes-flutter> (visibilidad pública autorizada)

**Fecha de corte:** 9 de diciembre de 2026

**Estado:** código y documentación sincronizados; análisis estático y compilación release verificados; aplicación ejecutada en un dispositivo Android físico con cuatro casos de caja negra superados y evidencias en `docs/capturas/`; el resto de casos, las pruebas de caja blanca y la medición de RNF2 siguen pendientes.

**Artefactos de entrega en el repositorio:**

| Carpeta / archivo | Contenido |
|---|---|
| `Documentacion_Proyecto_10.md` | Este informe (requerimientos, casos de uso, clases, trazabilidad, pruebas, McCabe). |
| `docs/diagramas/*.puml` | Fuentes PlantUML: casos de uso, clases, secuencias de búsqueda y consulta, actividades y despliegue. |
| `docs/diagramas/08_mccabe_busqueda.*`, `09_mccabe_consulta.*` | Grafos de flujo de McCabe (`.dot`, `.svg`, `.png`). |
| `docs/trazabilidad/*.csv` | Seis matrices de trazabilidad listas para Excel o para importar en ReqView. |
| `docs/capturas/*.png` | Evidencias de ejecución en Android (9/12/2026). |

## 1. Introducción y alcance

El sistema permite registrar pacientes, buscarlos, registrar consultas médicas y consultar el historial de cada paciente. Se utiliza almacenamiento local y un mecanismo de acceso mediante contraseña para proteger los datos. El propósito académico es aplicar trazabilidad de requisitos, modelado UML, pruebas de caja negra y blanca y complejidad ciclomática de McCabe, manteniendo el software pequeño y delimitado.

**Objetivo general:** implementar y evaluar un sistema móvil de registro de pacientes conforme a los cuatro requisitos funcionales y dos no funcionales asignados.

**Fuera de alcance:** citas, facturación, gestión de médicos, múltiples usuarios, servicios remotos, exportaciones y estadísticas. Utilizar exclusivamente datos ficticios durante las pruebas.

**Base documental:** fotografías de las consignas del docente del 3 de diciembre de 2026 y código fuente del repositorio en el commit indicado. Los campos, validaciones y decisiones de implementación que se detallan a continuación proceden del código, no son requisitos adicionales dictados por el docente.

### Estado de versión y verificación

- `84c94af` — implementación inicial del sistema de registro de pacientes.
- `28f68ac` — fortalecimiento de confidencialidad, validaciones y formularios.
- `c635dec`, `4309bbb` — primera versión de esta documentación y normalización de formato.
- `446cbe6` — registro en consola (solo compilaciones debug) de los fallos al abrir el acceso seguro, para diagnosticar el defecto DEF-01.
- Corrección posterior (sección 12): apertura de la base cifrada en Android (`rawQuery` para `PRAGMA secure_delete`) y `FLAG_SECURE` limitado a compilaciones no depurables para poder capturar evidencias.
- `flutter analyze` — finalizado sin problemas.
- `flutter build apk --release` — finalizado correctamente en 53,2 s.
- APK generado: `build/app/outputs/flutter-apk/app-release.apk` (65.182.963 bytes).
- SHA-256 del APK: `B7E6268C606DBF140354572C158815367C9FB071DCD62072CE1CDDF1549F6068`.
- El 9/12/2026 la compilación debug se ejecutó en un dispositivo Android físico (sin SIM). Se verificó el acceso inicial, el registro y la búsqueda de un paciente ficticio y la apertura del formulario de consulta (sección 8). La compilación y estas ejecuciones no sustituyen el resto de pruebas ni la medición de RNF2.

## 2. Requerimientos

| ID | Requerimiento del docente | Comportamiento y criterio de aceptación derivado del código |
|---|---|---|
| RF1 | Registrar paciente. | Guardar CI, nombres, apellidos, nacimiento y teléfono válidos. Rechazar CI duplicada, campos vacíos o formatos inválidos. |
| RF2 | Buscar paciente. | Buscar por CI exacta (si comienza con dígito) o nombre/apellido por coincidencia parcial. Mostrar resultados, ausencia de coincidencias o error de validación. |
| RF3 | Registrar consulta médica. | Seleccionar un paciente existente y guardar fecha, motivo, diagnóstico y tratamiento no vacíos. Rechazar fecha futura o anterior a 1900. |
| RF4 | Consultar historial. | Mostrar únicamente las consultas del paciente seleccionado, ordenadas por fecha descendente y por ID descendente en empate. Informar si no existen consultas. |
| RNF1 | Confidencialidad de datos. | Requerir contraseña local, almacenar únicamente un verificador derivado con sal, utilizar SQLCipher con clave aleatoria en almacenamiento seguro, bloquear la sesión al pasar a segundo plano e impedir capturas Android. Verificar estos mecanismos en dispositivo. |
| RNF2 | Respuesta menor a 2 segundos. | Medir cada operación desde la acción del usuario hasta el resultado visible; cada medición aceptada debe ser estrictamente menor a 2.000 ms, bajo condiciones de prueba documentadas. |

### Reglas de negocio implementadas

- CI: 5–10 dígitos, con complemento opcional de 1–4 caracteres alfanuméricos precedido por guion; se normaliza a mayúsculas. Es una regla del software, no una certificación del formato oficial boliviano.
- Nombres y apellidos: no vacíos, máximo 80 caracteres; admiten letras españolas, espacios, guiones y apóstrofes. Los espacios repetidos se normalizan.
- Teléfono: 7–15 dígitos, con `+` inicial opcional; espacios, paréntesis y guiones se eliminan antes de validar.
- Fechas: desde el año 1900 hasta el día actual; la hora se descarta.
- Consulta: motivo hasta 500 caracteres; diagnóstico y tratamiento hasta 1.000 caracteres cada uno.
- CI única en base de datos; consulta vinculada a un paciente por clave foránea.
- Acceso local: contraseña de 8–128 caracteres, confirmación inicial y verificador PBKDF2-HMAC-SHA256 con sal aleatoria y 100.000 iteraciones. El formato anterior se migra al desbloquear correctamente; no existe gestión de roles.

## 3. Casos de uso

**Actor:** operador autorizado (actor conceptual único; el sistema no distingue roles). Los cuatro casos principales corresponden directamente a los RF. Acceder y cerrar sesión son funciones de soporte de RNF1.

```mermaid
flowchart LR
    U["Operador autorizado"]
    subgraph S["Sistema de registro de pacientes"]
      direction TB
      A([CU-00 Acceder])
      B([CU-01 Registrar paciente])
      C([CU-02 Buscar paciente])
      D([CU-03 Registrar consulta médica])
      E([CU-04 Consultar historial])
      F([CU-05 Cerrar sesión])
    end
    U --- A
    U --- B
    U --- C
    U --- D
    U --- E
    U --- F
    D -. "«include»" .-> C
    E -. "«include»" .-> C
```

*Fuente PlantUML: `docs/diagramas/01_casos_de_uso.puml`. Secuencias complementarias: `03_secuencia_busqueda.puml` y `04_secuencia_consulta.puml`. Diagrama de casos de uso en notación UML simplificada con Mermaid. La inclusión indica que los flujos de consulta e historial reutilizan la búsqueda para seleccionar al paciente. El acceso es precondición de los cuatro casos principales.*

### CU-00 — Acceder al sistema (RNF1)

- Precondición: aplicación iniciada.
- Flujo principal: si no existe contraseña, el operador ingresa y confirma una de 8–128 caracteres; el sistema crea sal y verificador derivado, genera la clave de base de datos y guarda el registro en `FlutterSecureStorage`. Si existe, deriva y compara el verificador en tiempo constante, obtiene la clave y abre la base de datos. Se muestra el menú.
- Alternativos: contraseñas distintas, contraseña corta, contraseña incorrecta o error al abrir el almacenamiento; se muestra un mensaje y no se habilita el menú.
- Postcondición: acceso habilitado solamente si se abre la base de datos.

### CU-01 — Registrar paciente (RF1)

- Precondición: sesión abierta.
- Flujo principal: seleccionar Registrar paciente, ingresar CI, nombres, apellidos, nacimiento y teléfono, pulsar Guardar paciente; validar, verificar unicidad, insertar y mostrar confirmación.
- Alternativos: nacimiento no seleccionado, datos inválidos, CI duplicada o error de persistencia; mostrar mensaje y no confirmar registro.
- Postcondición: paciente persistido con ID único si la operación es exitosa.

### CU-02 — Buscar paciente (RF2)

- Precondición: sesión abierta.
- Flujo principal: ingresar criterio y pulsar Buscar; eliminar espacios externos; si inicia con dígito, validar CI y buscar coincidencia exacta; de otro modo, buscar coincidencia parcial de nombre o apellido. Mostrar resultados. En búsqueda directa, seleccionar para visualizar datos.
- Alternativos: criterio vacío, CI inválida, sin coincidencias o error de consulta.
- Postcondición: lista o mensaje; sin modificación de datos.

### CU-03 — Registrar consulta médica (RF3)

- Precondición: sesión abierta y paciente existente.
- Flujo principal: seleccionar Registrar consulta médica; ejecutar búsqueda y seleccionar paciente; ingresar fecha, motivo, diagnóstico y tratamiento; pulsar Guardar consulta; verificar paciente, validar e insertar. Mostrar confirmación.
- Alternativos: paciente inexistente, campos vacíos, fecha inválida o error de persistencia. Si se cancela la selección, volver al menú sin registrar.
- Postcondición: consulta vinculada al paciente, disponible en el historial si la operación fue exitosa.

### CU-04 — Consultar historial (RF4)

- Precondición: sesión abierta y paciente existente.
- Flujo principal: seleccionar Consultar historial; buscar y seleccionar paciente; recuperar las consultas y mostrarlas ordenadas de más reciente a más antigua.
- Alternativos: sin consultas, mostrar «No hay consultas registradas.»; ante error, mostrar mensaje y permitir reintentar.
- Postcondición: historial visualizado sin modificación de datos.

### CU-05 — Cerrar o bloquear sesión (RNF1)

- Precondición: sesión abierta.
- Flujo principal: pulsar cerrar sesión o enviar la aplicación a segundo plano; cambiar a pantalla de acceso y cerrar la base de datos.
- Alternativo: si falla el cierre de base de datos, se maneja el error; verificar comportamiento real en Android.
- Postcondición esperada: acceso bloqueado nuevamente.

## 4. Diseño y diagrama de clases

La arquitectura separa presentación (`lib/screens`), lógica (`lib/services`), persistencia (`lib/data`) y entidades (`lib/models`). Las pantallas reciben servicios; los servicios reciben repositorios; estos utilizan `DatabaseService`. No se necesita backend.

```mermaid
classDiagram
    direction TB
    class PatientRegistryApp
    class _PatientRegistryAppState {
      -DatabaseService _db
      -AuthService _auth
      -PatientService _patients
      -ConsultationService _consultations
      -bool _unlocked
      +initState()
      +dispose()
      +didChangeAppLifecycleState(state)
      -_unlock(key)
      -_logout()
    }
    class HomeScreen {
      +PatientService patients
      +ConsultationService consultations
      -_registerPatient(context)
      -_search(context, purpose)
    }
    class LoginScreen {
      +AuthService auth
      +onUnlock
    }
    class PatientFormScreen {
      +PatientService service
    }
    class PatientSearchScreen {
      +PatientService service
      +SearchPurpose purpose
    }
    class ConsultationFormScreen {
      +Patient patient
      +ConsultationService service
    }
    class HistoryScreen {
      +Patient patient
      +ConsultationService service
    }
    class PatientService {
      -PatientRepository _repository
      +registerPatient(patient) Future~int~
      +searchPatients(input) Future~List~
    }
    class ConsultationService {
      -ConsultationRepository _repository
      -PatientRepository _patients
      +registerConsultation(patientId,date,reason,diagnosis,treatment) Future~int~
      +getPatientHistory(patientId) Future~List~
    }
    class AuthService {
      -FlutterSecureStorage _storage
      +isConfigured() Future~bool~
      +configure(password) Future~String~
      +unlock(password) Future~String~
      -_save(password,salt,databaseKey) Future~void~
    }
    class PatientRepository {
      -DatabaseService _database
      +insert(patient)
      +existsByCi(ci)
      +existsById(id)
      +searchByCi(ci)
      +searchByName(name)
    }
    class ConsultationRepository {
      -DatabaseService _database
      +insert(consultation)
      +findByPatient(patientId)
    }
    class DatabaseService {
      -Database _database
      +open(key)
      +close()
    }
    class Patient {
      +int id
      +String ci
      +String firstName
      +String lastName
      +DateTime birthDate
      +String phone
      +fullName
      +toMap()
      +fromMap(map)
    }
    class MedicalConsultation {
      +int id
      +int patientId
      +DateTime date
      +String reason
      +String diagnosis
      +String treatment
      +toMap()
      +fromMap(map)
    }
    PatientRegistryApp ..> _PatientRegistryAppState
    _PatientRegistryAppState ..|> WidgetsBindingObserver
    _PatientRegistryAppState --> AuthService
    _PatientRegistryAppState --> DatabaseService
    _PatientRegistryAppState --> PatientService
    _PatientRegistryAppState --> ConsultationService
    _PatientRegistryAppState ..> LoginScreen
    _PatientRegistryAppState ..> HomeScreen
    LoginScreen --> AuthService
    HomeScreen ..> PatientFormScreen
    HomeScreen ..> PatientSearchScreen
    HomeScreen ..> ConsultationFormScreen
    HomeScreen ..> HistoryScreen
    HomeScreen --> PatientService
    HomeScreen --> ConsultationService
    PatientFormScreen --> PatientService
    PatientSearchScreen --> PatientService
    ConsultationFormScreen --> ConsultationService
    HistoryScreen --> ConsultationService
    ConsultationFormScreen --> Patient
    HistoryScreen --> Patient
    PatientService --> PatientRepository
    ConsultationService --> PatientRepository
    ConsultationService --> ConsultationRepository
    PatientRepository --> DatabaseService
    ConsultationRepository --> DatabaseService
    PatientRepository ..> Patient
    ConsultationRepository ..> MedicalConsultation
    Patient "1" -- "0..*" MedicalConsultation : patientId
```

*Fuente PlantUML equivalente y más detallada (tipos de parámetros y retorno, enum `SearchPurpose`, `AppException`, multiplicidades): `docs/diagramas/02_clases.puml`. Vista de clases relevantes para los requerimientos. Se omiten widgets reutilizables, clases de estado de formularios y tipos de Flutter por legibilidad. Los métodos de repositorio se presentan abreviados. Los IDs de las entidades son `int?` en Dart hasta que exista registro persistido; el vínculo de consulta a paciente es obligatorio (`int patientId`).*

### Modelo de datos

```mermaid
erDiagram
  PATIENTS ||--o{ CONSULTATIONS : tiene
  PATIENTS {
    int id PK
    string ci UK
    string first_name
    string last_name
    string birth_date
    string phone
  }
  CONSULTATIONS {
    int id PK
    int patient_id FK
    string date
    string reason
    string diagnosis
    string treatment
  }
```

La tabla `patients` posee CI única e índice de nombres; `consultations` posee índice compuesto `(patient_id, date DESC, id DESC)`. Las fechas se guardan como texto ISO 8601. Las búsquedas parametrizadas y el escape de comodines evitan interpretar los caracteres de entrada como SQL o patrones no intencionados. Al abrir la base se habilitan claves foráneas y `PRAGMA secure_delete = ON`.

## 5. Matriz de trazabilidad

| Requisito | Caso de uso | Clase de presentación | Clase de lógica / método | Persistencia / componente | Pruebas |
|---|---|---|---|---|---|
| RF1 | CU-01 | PatientFormScreen, HomeScreen | PatientService.registerPatient | PatientRepository.existsByCi, insert; Patient | CN-01–07, CN-29 |
| RF2 | CU-02 | PatientSearchScreen, HomeScreen | PatientService.searchPatients | PatientRepository.searchByCi, searchByName; Patient | CN-08–13; CB-B01–07 |
| RF3 | CU-03 | PatientSearchScreen, ConsultationFormScreen | ConsultationService.registerConsultation | PatientRepository.existsById; ConsultationRepository.insert; MedicalConsultation | CN-14–18, CN-30; CB-C01–11 |
| RF4 | CU-04 | PatientSearchScreen, HistoryScreen | ConsultationService.getPatientHistory | PatientRepository.existsById; ConsultationRepository.findByPatient | CN-19–21 |
| RNF1 | CU-00, CU-05 | LoginScreen, HomeScreen, PatientRegistryApp | AuthService.configure, unlock, _save; _PatientRegistryAppState._unlock, _logout, didChangeAppLifecycleState | FlutterSecureStorage; DatabaseService.open, close; MainActivity/FLAG_SECURE | CN-22–28; SEG-01–05 |
| RNF2 | CU-01–04 | Formularios, búsqueda e historial | PatientService; ConsultationService | PatientRepository; ConsultationRepository; DatabaseService (índices) | PERF-01–04 |

Las matrices separadas exigidas por el taller (requerimientos–casos de uso, casos de uso–clases, requerimientos–clases, requerimientos–métodos, requerimientos–pruebas y matriz integral) están en `docs/trazabilidad/` como CSV con separador `;` y codificación UTF-8 con BOM, para abrirse directamente en Excel o importarse en ReqView.

**Trazabilidad inversa:** cada caso funcional CU-01–04 corresponde a RF1–4 respectivamente. Los casos CU-00 y CU-05 existen como soporte de RNF1. No se asignan requisitos ficticios a componentes técnicos.

## 6. Plan de pruebas de caja negra

### 6.1 Entorno y datos

- Dispositivo Android real o emulador; registrar modelo, versión de Android, RAM, versión del APK y fecha de ejecución.
- Preparar una base de prueba nueva. No introducir datos médicos reales.
- Datos sintéticos: paciente A: CI `1234567`, Ana Prueba, nacimiento 2000-01-01, teléfono `70000001`; paciente B: CI `7654321`, Bruno Ensayo, nacimiento 1999-05-10, teléfono `70000002`. Contraseña de prueba `Prueba123!` (solo entorno de prueba).
- Consulta A1: 2026-01-10, motivo «Motivo A1», diagnóstico «Diagnóstico A1», tratamiento «Tratamiento A1». A2: 2026-02-10 con textos A2. Ajustar las fechas si se ejecuta antes de ellas.
- Cada caso debe registrar resultado observado, estado PASS/FAIL/BLOQUEADO, evidencia y defecto si corresponde. La tabla siguiente es un diseño, no una ejecución.

### 6.2 Casos funcionales y de acceso

| ID | Req. | Entrada / acción (sesión abierta salvo acceso) | Resultado esperado | Estado |
|---|---|---|---|---|
| CN-01 | RF1 | Registrar A con datos válidos y CI aún no registrada | «Paciente registrado correctamente.»; A buscable | PASS (9/12) — `04-paciente-registrado.png` |
| CN-02 | RF1 | Registrar A nuevamente | «Ya existe un paciente con esa cédula.»; no duplicar | Pendiente |
| CN-03 | RF1 | CI `1234` con demás datos válidos | «Cédula de identidad inválida.» | Pendiente |
| CN-04 | RF1 | Nombre vacío; demás datos válidos y CI nueva | «Completa nombres y apellidos.» | Pendiente |
| CN-05 | RF1 | Teléfono `123456`; demás datos válidos | «Teléfono inválido.» | Pendiente |
| CN-06 | RF1 | Intentar guardar sin elegir nacimiento | «Selecciona la fecha de nacimiento.» | Pendiente |
| CN-07 | RF1 | CI `12345` y teléfono `1234567`; datos restantes válidos, CI nueva | Registro permitido (límites inferiores) | Pendiente |
| CN-08 | RF2 | Buscar `1234567` con A existente | Mostrar A | PASS (9/12) — `05-busqueda-resultado.png` |
| CN-09 | RF2 | Buscar `Ana` | Mostrar A por coincidencia de nombre | Pendiente |
| CN-10 | RF2 | Buscar `Prueba` | Mostrar A por apellido | Pendiente |
| CN-11 | RF2 | Buscar tres espacios | «Ingresa una cédula, nombre o apellido.» | Pendiente |
| CN-12 | RF2 | Buscar `12` | «Cédula de búsqueda inválida.» | Pendiente |
| CN-13 | RF2 | Buscar `SinCoincidenciaXYZ` (no registrada) | «No se encontraron pacientes.» | Pendiente |
| CN-14 | RF3 | Seleccionar A, registrar A1 con datos completos | «Consulta registrada correctamente.»; aparece A1 | Pendiente |
| CN-15 | RF3 | Seleccionar A, motivo vacío, demás válidos | «Ingresa el motivo de consulta.» | Pendiente |
| CN-16 | RF3 | Diagnóstico vacío, demás válidos | «Ingresa el diagnóstico.» | Pendiente |
| CN-17 | RF3 | Tratamiento vacío, demás válidos | «Ingresa el tratamiento.» | Pendiente |
| CN-18 | RF3 | Intentar seleccionar una fecha futura en selector | No debe permitir seleccionar un día posterior al actual | PASS (9/12) — `03-fecha-dialogo.png` |
| CN-19 | RF4 | Con A1 y A2 registradas, consultar A | Mostrar A2 antes de A1 | Pendiente |
| CN-20 | RF4 | Registrar B sin consultas; consultar B | «No hay consultas registradas.» | Pendiente |
| CN-21 | RF4 | Cerrar app, abrir, desbloquear y consultar A | Persisten A1/A2; no aparecen consultas de otros pacientes | Pendiente |
| CN-22 | RNF1 | Primer acceso, contraseña `1234567` y confirmación igual | «Usa al menos 8 caracteres.» | Pendiente |
| CN-23 | RNF1 | Contraseña inicial y confirmación distintas | «Las contraseñas no coinciden.» | Pendiente |
| CN-24 | RNF1 | Configurar `Prueba123!` y confirmarla | Abre menú de operaciones | PASS (9/12) — `02-menu-principal.png` |
| CN-25 | RNF1 | Tras cerrar sesión, introducir contraseña incorrecta | «Contraseña incorrecta.»; menú inaccesible | Pendiente |
| CN-26 | RNF1 | Introducir contraseña correcta y después cerrar sesión | Menú al ingresar; pantalla de acceso al salir | Pendiente |
| CN-27 | RNF1 | Con sesión abierta, enviar la aplicación a segundo plano y volver | Pantalla de acceso; base cerrada y datos no visibles | Pendiente |
| CN-28 | RNF1 | Intentar configurar una contraseña de 129 caracteres | «La contraseña no puede superar 128 caracteres.» | Pendiente |
| CN-29 | RF1 | Registrar nombres con caracteres no admitidos o más de 80 caracteres | Mensaje específico; no insertar paciente | Pendiente |
| CN-30 | RF3 | Superar 500 caracteres en motivo o 1.000 en diagnóstico/tratamiento | «Uno de los textos supera la longitud permitida.»; no insertar consulta | Pendiente |

**Orden recomendado:** configurar acceso (CN-22–24 y CN-28), ejecutar RF1–4 en orden de dependencias, luego verificar persistencia y bloqueo de sesión (CN-21 y CN-25–27). Ejecutar CN-29–30 con datos sintéticos en una base controlada. Restaurar datos cuando un caso requiera un estado específico. CN-19 requiere registrar A2 adicionalmente a A1; CN-20 requiere B registrado.

### 6.3 Técnicas de diseño

- Partición de equivalencia: entradas válidas e inválidas, CI existente/no existente, consultas con/sin historial, contraseña correcta/incorrecta.
- Valores límite: CI 4/5/10/11 dígitos; teléfono 6/7/15/16 dígitos; nombres 79/80/81 caracteres; contraseña 7/8/128/129 caracteres; motivo 499/500/501; diagnóstico y tratamiento 999/1.000/1.001; fechas 1899/1900/hoy/mañana. Los valores no cubiertos explícitamente en CN pueden añadirse al ejecutar variantes con datos válidos restantes.
- Pruebas negativas de integridad: intentar duplicar CI y verificar que los registros existentes no se alteren.

### 6.4 Confidencialidad (RNF1)

| ID | Procedimiento | Criterio esperado | Estado |
|---|---|---|---|
| SEG-01 | Cerrar sesión y reiniciar app; intentar acceder sin contraseña | Pantalla de acceso; datos no visibles | Pendiente |
| SEG-02 | En dispositivo de prueba autorizado, obtener copia de `patients.db` mediante un entorno de depuración apropiado; intentar abrirla con SQLite sin clave | No se pueden consultar tablas ni datos sin clave SQLCipher | Pendiente |
| SEG-03 | Inspeccionar manifiesto, logs y registro de `FlutterSecureStorage` en dispositivo de prueba | Respaldo deshabilitado; sin datos médicos ni claves en logs; contraseña no almacenada en texto recuperable | Pendiente |
| SEG-04 | Con el **APK release**, intentar captura de pantalla y observar miniatura de aplicaciones recientes en pantallas autenticadas | Android bloquea captura y contenido reciente mediante `FLAG_SECURE` | Pendiente (las capturas de `docs/capturas/` proceden de la compilación debug, que no aplica `FLAG_SECURE`) |
| SEG-05 | Abrir sesión, enviar la app a segundo plano y volver | La sesión se bloquea y requiere nuevamente la contraseña | Pendiente |

**Observación de seguridad del código:** `AuthService` ya no guarda la contraseña en texto recuperable. Almacena sal aleatoria, verificador PBKDF2-HMAC-SHA256 (100.000 iteraciones), parámetros de derivación y `dbKey` dentro de `FlutterSecureStorage`; la derivación se ejecuta en un isolate para no bloquear la interfaz. Existe migración del registro heredado después de una autenticación correcta. La base usa SQLCipher y `secure_delete`; Android deshabilita respaldo, aplica `FLAG_SECURE` y la sesión se bloquea al pasar a estado `paused` o `hidden`. No existe límite de intentos ni temporizador de inactividad mientras la app permanece visible. No declarar confidencialidad integral verificada antes de ejecutar SEG-01–05. El software es académico y no está validado para datos clínicos reales.

### 6.5 Rendimiento (RNF2)

Propuesta de protocolo: Android de prueba con 1.000 pacientes ficticios y 5.000 consultas ficticias; preparar datos mediante un mecanismo de prueba externo al producto, no como nueva funcionalidad. Ejecutar 10 repeticiones de cada operación con base previamente abierta, anotando tiempos en milisegundos desde pulsación hasta confirmación/resultado visible. Hacer también una medición inicial en frío por operación y declarar sus condiciones. Usar temporización instrumentada o grabación con resolución conocida. Registrar mínimo, máximo y promedio; aceptar únicamente si todas las mediciones del escenario son < 2.000 ms. Los tamaños de datos y repeticiones son decisiones de prueba propuestas, no exigencias del docente.

| ID | Operación | Condición | Criterio | Resultado |
|---|---|---|---|---|
| PERF-01 | Registrar paciente | CI diferente por repetición | < 2.000 ms | No medido |
| PERF-02 | Buscar paciente | CI exacta y nombre parcial, con y sin coincidencias | < 2.000 ms | No medido |
| PERF-03 | Registrar consulta | Paciente existente, datos válidos | < 2.000 ms | No medido |
| PERF-04 | Consultar historial | Paciente con múltiples consultas | < 2.000 ms | No medido |

Las operaciones usan `Future`, consultas parametrizadas e índices; esto favorece el rendimiento pero no demuestra el requisito. La búsqueda de nombre con `%texto%` y concatenación puede recorrer registros; evaluar especialmente PERF-02.

## 7. Pruebas de caja blanca y complejidad ciclomática de McCabe

### 7.1 Convención de análisis

Se analiza el cuerpo de cada método de servicio, sin expandir los métodos llamados. Se usa un único nodo de salida para retornos y excepciones explícitas. Para un grafo conectado, V(G) = E − N + 2, donde E son aristas y N nodos. La comprobación equivalente es decisiones binarias + 1. Se descomponen los operadores `||` por evaluación de cortocircuito y se incluye la bifurcación normal/excepción `DatabaseException` del bloque `try`. No se modelan excepciones implícitas de toda llamada externa. Si el docente excluye la arista de excepción, el segundo módulo da V(G)=10; si además cuenta la validación compuesta de longitudes como una sola decisión, da V(G)=8. Se mantiene una sola convención principal en los grafos y caminos de este documento.

### 7.2 Módulo 1 — Búsqueda de pacientes

**Archivo:** `lib/services/patient_service.dart`

**Clase y método:** `PatientService.searchPatients(String input)`

Código fuente analizado:

```dart
Future<List<Patient>> searchPatients(String input) async {
  final query = input.trim();
  if (query.isEmpty) throw const AppException('Ingresa una cédula, nombre o apellido.');
  final List<Patient> results;
  if (RegExp(r'^\d').hasMatch(query)) {
    final ci = _normalizeCi(query);
    if (!ciPattern.hasMatch(ci)) throw const AppException('Cédula de búsqueda inválida.');
    results = await _repository.searchByCi(ci);
  } else {
    if (query.length > 80 || !_namePattern.hasMatch(query)) {
      throw const AppException('Criterio de búsqueda inválido.');
    }
    results = await _repository.searchByName(query);
  }
  if (results.isEmpty) return const <Patient>[];
  return results;
}
```

```mermaid
flowchart TD
  N1([1 Inicio y trim]) --> N2{2 ¿Vacío?}
  N2 -- Sí --> N3[3 Error criterio vacío]
  N2 -- No --> N4{4 ¿Inicia con dígito?}
  N4 -- Sí --> N5[5 Normalizar CI]
  N5 --> N6{6 ¿CI válida?}
  N6 -- No --> N7[7 Error CI inválida]
  N6 -- Sí --> N8[8 Buscar CI]
  N4 -- No --> N9{9 ¿Longitud mayor a 80?}
  N9 -- Sí --> N11[11 Error criterio inválido]
  N9 -- No --> N10{10 ¿Patrón de nombre inválido?}
  N10 -- Sí --> N11
  N10 -- No --> N12[12 Buscar nombre]
  N8 --> N13{13 ¿Resultados vacíos?}
  N12 --> N13
  N13 -- Sí --> N14[14 Retornar lista vacía]
  N13 -- No --> N15[15 Retornar resultados]
  N3 --> N16([16 Fin])
  N7 --> N16
  N11 --> N16
  N14 --> N16
  N15 --> N16
```

**Aristas:** 1→2, 2→3, 2→4, 3→16, 4→5, 4→9, 5→6, 6→7, 6→8, 7→16, 8→13, 9→11, 9→10, 10→11, 10→12, 11→16, 12→13, 13→14, 13→15, 14→16, 15→16.

- N = 16; E = 21; componente conectado P = 1.
- V(G) = 21 − 16 + 2 = **7**.
- Decisiones: 2, 4, 6, 9, 10 y 13; V(G) = 6 + 1 = **7**.

Grafo renderizado: `docs/diagramas/08_mccabe_busqueda.svg` (fuente `.dot`; actividad UML en `05_actividad_busqueda.puml`).

**Siete caminos independientes y casos de prueba:** usar repositorio controlado (doble de prueba) para definir coincidencias y verificar qué método recibe la consulta.

| Caso | Camino | Entrada / condición | Resultado esperado |
|---|---|---|---|
| CB-B01 | 1-2-3-16 | `"   "` | AppException por criterio vacío; no llamar repositorio |
| CB-B02 | 1-2-4-5-6-7-16 | `"12"` | AppException por CI inválida; no llamar repositorio |
| CB-B03 | 1-2-4-5-6-8-13-15-16 | `"1234567"`, repositorio devuelve A | Normalizar; llamar `searchByCi`; devolver A |
| CB-B04 | 1-2-4-9-11-16 | criterio alfabético de 81 caracteres | AppException por longitud; no llamar repositorio |
| CB-B05 | 1-2-4-9-10-11-16 | `"Ana@"` | AppException por patrón inválido; no llamar repositorio |
| CB-B06 | 1-2-4-9-10-12-13-15-16 | `"Ana"`, repositorio devuelve A | Llamar `searchByName`; devolver A |
| CB-B07 | 1-2-4-9-10-12-13-14-16 | `"SinCoincidenciaXYZ"`, repositorio devuelve [] | Retornar lista vacía |

Estado de todos los caminos: pendientes de ejecución. El caso adicional de CI válida sin coincidencias es útil, pero no aumenta la base independiente de siete.

### 7.3 Módulo 2 — Registro de consultas

**Archivo:** `lib/services/consultation_service.dart`

**Clase y método:** `ConsultationService.registerConsultation(...)`

Código fuente analizado:

```dart
Future<int> registerConsultation({required int patientId, required DateTime date,
  required String reason, required String diagnosis, required String treatment}) async {
  if (!await _patients.existsById(patientId)) {
    throw const AppException('El paciente no existe.');
  }
  if (reason.trim().isEmpty) throw const AppException('Ingresa el motivo de consulta.');
  if (diagnosis.trim().isEmpty) throw const AppException('Ingresa el diagnóstico.');
  if (treatment.trim().isEmpty) throw const AppException('Ingresa el tratamiento.');
  if (reason.trim().length > 500 || diagnosis.trim().length > 1000 ||
      treatment.trim().length > 1000) {
    throw const AppException('Uno de los textos supera la longitud permitida.');
  }
  final day = dateOnly(date);
  if (day.isAfter(dateOnly(DateTime.now())) || day.year < 1900) {
    throw const AppException('Fecha de consulta inválida.');
  }
  try {
    return await _repository.insert(MedicalConsultation(patientId: patientId, date: day,
      reason: reason.trim(), diagnosis: diagnosis.trim(), treatment: treatment.trim()));
  } on DatabaseException {
    throw const AppException('No se pudo guardar la consulta.');
  }
}
```

```mermaid
flowchart TD
  N1([1 Inicio]) --> N2{2 ¿Paciente existe?}
  N2 -- No --> N3[3 Error paciente inexistente]
  N2 -- Sí --> N4{4 ¿Motivo vacío?}
  N4 -- Sí --> N5[5 Error motivo]
  N4 -- No --> N6{6 ¿Diagnóstico vacío?}
  N6 -- Sí --> N7[7 Error diagnóstico]
  N6 -- No --> N8{8 ¿Tratamiento vacío?}
  N8 -- Sí --> N9[9 Error tratamiento]
  N8 -- No --> N10{10 ¿Motivo supera 500?}
  N10 -- Sí --> N13[13 Error longitud]
  N10 -- No --> N11{11 ¿Diagnóstico supera 1000?}
  N11 -- Sí --> N13
  N11 -- No --> N12{12 ¿Tratamiento supera 1000?}
  N12 -- Sí --> N13
  N12 -- No --> N14{14 Normalizar fecha: ¿futura?}
  N14 -- Sí --> N16[16 Error fecha inválida]
  N14 -- No --> N15{15 ¿Año menor a 1900?}
  N15 -- Sí --> N16
  N15 -- No --> N17[17 Intentar insertar]
  N17 -- Éxito --> N18[18 Retornar ID]
  N17 -- DatabaseException --> N19[19 Error persistencia]
  N3 --> N20([20 Fin])
  N5 --> N20
  N7 --> N20
  N9 --> N20
  N13 --> N20
  N16 --> N20
  N18 --> N20
  N19 --> N20
```

**Aristas:** 1→2, 2→3, 2→4, 3→20, 4→5, 4→6, 5→20, 6→7, 6→8, 7→20, 8→9, 8→10, 9→20, 10→13, 10→11, 11→13, 11→12, 12→13, 12→14, 13→20, 14→16, 14→15, 15→16, 15→17, 16→20, 17→18, 17→19, 18→20, 19→20.

- N = 20; E = 29; P = 1.
- V(G) = 29 − 20 + 2 = **11**.
- Decisiones/bifurcaciones: 2, 4, 6, 8, 10, 11, 12, 14, 15 y 17; V(G) = 10 + 1 = **11**.

Grafo renderizado: `docs/diagramas/09_mccabe_consulta.svg` (fuente `.dot`; actividad UML en `06_actividad_consulta.puml`).

**Once caminos independientes:** para los casos no indicados usar paciente A existente, fecha de hoy, motivo `Motivo`, diagnóstico `Diagnóstico`, tratamiento `Tratamiento`, y repositorio que devuelve ID 1. Los casos de fecha inválida, paciente inexistente y textos que exceden los límites se prueban directamente en el servicio. Para CB-C11, simular específicamente `DatabaseException` con un doble de repositorio o una prueba de integración controlada.

| Caso | Camino | Entrada / condición modificada | Resultado esperado |
|---|---|---|---|
| CB-C01 | 1-2-3-20 | `patientId` inexistente | AppException «El paciente no existe.»; sin insert |
| CB-C02 | 1-2-4-5-20 | `reason` = espacios | AppException por motivo; sin insert |
| CB-C03 | 1-2-4-6-7-20 | `diagnosis` vacío | AppException por diagnóstico; sin insert |
| CB-C04 | 1-2-4-6-8-9-20 | `treatment` vacío | AppException por tratamiento; sin insert |
| CB-C05 | 1-2-4-6-8-10-13-20 | motivo de 501 caracteres | AppException por longitud; sin insert |
| CB-C06 | 1-2-4-6-8-10-11-13-20 | diagnóstico de 1.001 caracteres | AppException por longitud; sin insert |
| CB-C07 | 1-2-4-6-8-10-11-12-13-20 | tratamiento de 1.001 caracteres | AppException por longitud; sin insert |
| CB-C08 | 1-2-4-6-8-10-11-12-14-16-20 | `date` = mañana | AppException «Fecha de consulta inválida.»; sin insert |
| CB-C09 | 1-2-4-6-8-10-11-12-14-15-16-20 | `date` = 1899-12-31 | AppException «Fecha de consulta inválida.»; sin insert |
| CB-C10 | 1-2-4-6-8-10-11-12-14-15-17-18-20 | datos válidos; insert devuelve 1 | Retornar ID 1; insert con datos normalizados |
| CB-C11 | 1-2-4-6-8-10-11-12-14-15-17-19-20 | datos válidos; insert lanza `DatabaseException` | AppException «No se pudo guardar la consulta.» |

Estado de todos los caminos: pendientes de ejecución.

### 7.4 Resumen de McCabe

| Módulo | Nodos | Aristas | V(G) | Caminos diseñados | Caminos ejecutados |
|---|---:|---:|---:|---:|---:|
| Búsqueda de pacientes | 16 | 21 | 7 | 7 | 0 |
| Registro de consultas | 20 | 29 | 11 | 11 | 0 |

La cobertura de caminos base se calculará después de la ejecución: caminos base cubiertos / caminos base diseñados × 100. Diseñar los 18 casos no implica haber alcanzado cobertura. El valor de McCabe tampoco garantiza ausencia de defectos.

## 8. Registro de ejecución y defectos

Plantilla a completar por cada caso ejecutado:

| Campo | Valor |
|---|---|
| ID del caso | |
| Versión / dispositivo / fecha | |
| Precondiciones y datos | |
| Resultado esperado | |
| Resultado observado | |
| Estado (PASS / FAIL / BLOQUEADO) | |
| Evidencia (captura, log o resultado automatizado) | |
| ID de defecto (si aplica) | |

Si existe un defecto, registrar ID, requisito asociado, pasos de reproducción, resultado esperado/real, severidad, evidencia y estado de corrección. No confundir los riesgos identificados mediante revisión estática con defectos reproducidos.

### 8.1 Ejecución en dispositivo Android (9 de diciembre de 2026)

Entorno: dispositivo Android físico, interfaz en español, sin tarjeta SIM; compilación **debug** del commit indicado con la corrección DEF-01 aplicada; base de datos nueva; datos ficticios del paciente A.

| ID | Resultado observado | Estado | Evidencia |
|---|---|---|---|
| CN-24 | Primer acceso: contraseña de prueba de 9 caracteres y confirmación iguales; se abre el menú principal con las cuatro operaciones (RF1–RF4). Se usó una contraseña distinta de `Prueba123!`, dentro de la misma clase de equivalencia válida. | PASS | `01-acceso.png`, `02-despues-acceso.png`, `02-menu-principal.png` |
| CN-18 | El selector de fecha de nacimiento muestra deshabilitados los días posteriores al 9/12/2026. | PASS | `03-fecha-dialogo.png`, `03-fecha-edicion.png` |
| CN-01 | Registro de Ana Prueba, CI 1234567, nacimiento 01/01/2000, teléfono 70000001: se muestra «Paciente registrado correctamente.» | PASS | `03-registrar-paciente.png`, `03-registrar-paciente-completo.png`, `04-paciente-registrado.png` |
| CN-08 | Búsqueda por CI `1234567`: se lista Ana Prueba, CI 1234567. | PASS | `05-buscar-paciente.png`, `05-busqueda-resultado.png` |
| CN-14 (parcial) | Desde «Registrar consulta médica» se busca y selecciona a Ana Prueba; se abre el formulario con fecha de hoy y contadores 0/500 y 0/1000. No hay evidencia del guardado. | Pendiente | `06-registrar-consulta.png`, `06-seleccionar-paciente.png`, `06-consulta-formulario.png` |

### 8.2 Defectos

| ID | Requisito | Descripción | Reproducción | Severidad | Estado |
|---|---|---|---|---|---|
| DEF-01 | RNF1 (bloquea RF1–RF4) | En Android, la apertura de la base cifrada fallaba y la pantalla de acceso mostraba «No se pudo abrir el acceso seguro.». `onConfigure` ejecutaba `PRAGMA secure_delete = ON` con `execute`; ese PRAGMA devuelve una fila y el controlador de Android solo admite sentencias que devuelven filas mediante `query`/`rawQuery`. | Instalar build anterior, configurar contraseña. | Crítica | Corregido: se usa `rawQuery`. Verificado por la ejecución de 8.1. |
| OBS-01 | RNF1 | `FLAG_SECURE` impedía obtener capturas de evidencia en la compilación de pruebas. | — | Observación | `MainActivity` aplica `FLAG_SECURE` solo si la app no es depurable; el APK release mantiene la protección. Verificar con SEG-04. |

**Estado actual:** 30 casos funcionales/de acceso, 5 comprobaciones de seguridad, 4 escenarios de rendimiento y 18 casos de caminos base diseñados. Ejecutados en dispositivo: CN-01, CN-08, CN-18 y CN-24 (PASS). Ningún caso de caja blanca ni de rendimiento fue ejecutado; no hay tiempos medidos. Un defecto crítico (DEF-01) fue detectado y corregido.

## 9. Preparación de la presentación del software (30 %)

1. Abrir la app en Android e ingresar con contraseña de prueba.
2. Registrar paciente A y mostrar confirmación.
3. Buscar por CI y nombre; demostrar una búsqueda sin coincidencias.
4. Registrar consulta para A e intentar guardar otra con campo vacío.
5. Consultar el historial; mostrar que se conserva después de reiniciar.
6. Cerrar sesión y comprobar acceso denegado con contraseña incorrecta.
7. Presentar la matriz de trazabilidad, los grafos de McCabe y las evidencias reales una vez ejecutadas las pruebas.

## 10. Conclusiones y pendientes

La revisión del código vigente (commit `446cbe6` con la corrección DEF-01) muestra implementaciones de RF1–RF4 y mecanismos orientados a RNF1/RNF2. La arquitectura permite seguir los requisitos hasta clases y métodos concretos. Tras las validaciones añadidas, los dos módulos exigidos tienen complejidad ciclomática 7 y 11 bajo la convención declarada. `flutter analyze` terminó sin problemas y el APK release fue generado correctamente; esto verifica análisis y compilación, no funcionamiento en dispositivo. La ejecución en un dispositivo Android físico confirmó el acceso, el registro y la búsqueda de pacientes, y permitió detectar y corregir el defecto DEF-01. Siguen pendientes el guardado de consultas y el historial en dispositivo, la observación del cifrado efectivo, las pruebas estructurales y la medición de RNF2.

**Ponderación del docente:** 40 % trazabilidad desde requerimientos hasta clases; 30 % presentación del software; 30 % pruebas de caja negra y blanca, incluidas las pruebas de complejidad ciclomática sobre los dos módulos asignados.


## 11. Alineación con los talleres de Ingeniería III y preparación de entrega

La asignación de proyectos finales del 3 de diciembre establece los entregables y su ponderación. La fecha de entrega recuperada de las indicaciones de clase es jueves 10 de diciembre de 2026. Los talleres previos sirven como guía metodológica, pero sus condiciones particulares no se trasladan automáticamente al proyecto final.

| Material trabajado en la materia | Aplicación a este proyecto |
|---|---|
| Taller 1 de SQA para requerimientos | Alcance, actor, clasificación RF/RNF e identificadores únicos. |
| Taller de trazabilidad con ReqView hasta diagrama de clases | Registrar requisitos, casos de uso, clases y pruebas; establecer relaciones y exportar matrices. |
| Taller de pruebas de software / caja negra | Particiones de equivalencia, valores límite y escenarios positivos y negativos. |
| Plantilla de Documento de Testing_enriquez.docx | Registrar por caso: identificador, descripción, precondiciones, datos de entrada, pasos, resultado esperado, resultado obtenido, estado y evidencias. |
| Prueba de caja blanca: caminos básicos y McCabe | Código real, grafo numerado, cálculo por regiones, aristas/nodos y decisiones, caminos independientes y pruebas estructurales. |

### 11.1 Preparación de ReqView

Crear un proyecto de ReqView para el sistema de pacientes, con documentos o secciones para requerimientos funcionales/no funcionales, casos de uso, clases y casos de prueba. Conservar los identificadores originales RF1–RF4 y RNF1–RNF2 como identificadores visibles o referencias, sin inventar requisitos. Vincular cada requisito con los casos de uso que lo satisfacen, cada caso de uso con las clases correspondientes y los casos de prueba con los requisitos verificados. Generar las vistas o matrices de requisitos–casos de uso, casos de uso–clases, requisitos–clases y requisitos–pruebas. Verificar que no existan requisitos sin cobertura. La sección 5 y los CSV de `docs/trazabilidad/` son la base para cargar dichos enlaces (ReqView permite importar CSV); no constituyen un archivo nativo ReqView ya construido.

### 11.2 Registro individual de prueba según plantilla docente

Para convertir cada caso de las secciones 6 y 7 al formato de la plantilla del docente, utilizar los siguientes campos (agregar la referencia al requisito y el tipo de prueba para asegurar trazabilidad):

| Campo | Contenido de ejemplo |
|---|---|
| Identificador | CN-08 |
| Descripción | Búsqueda de paciente por CI existente |
| Requisito | RF2 |
| Precondiciones | Sesión abierta; paciente A previamente registrado |
| Datos de entrada | CI 1234567 |
| Pasos a seguir | 1. Abrir búsqueda. 2. Introducir CI. 3. Pulsar Buscar. |
| Resultado esperado | Se muestra el paciente A correspondiente a la CI. |
| Resultado obtenido | Pendiente de ejecución |
| Estado | Pendiente |
| Evidencias | Pendientes; adjuntar captura real al ejecutar. |

### 11.3 Lista de verificación para la defensa

- [x] Código y versión identificados; repositorio sincronizado, sin datos médicos reales ni secretos detectados.
- [x] APK release compilado y hash registrado (el hash corresponde a `28f68ac`; recompilar tras DEF-01 y actualizar).
- [x] Aplicación ejecutada en Android físico: acceso, RF1 y RF2 demostrados con evidencias.
- [ ] Demostración en dispositivo de RF3 (guardado) y RF4.
- [x] Matrices de trazabilidad exportadas (`docs/trazabilidad/`) y diagramas PlantUML de casos de uso y clases concordantes con el código (`docs/diagramas/`).
- [ ] Proyecto nativo de ReqView con los enlaces cargados desde las matrices.
- [ ] Documento de testing siguiendo la plantilla del docente, con casos ejecutados, resultados y evidencias reales.
- [x] Dos análisis de McCabe con grafo renderizado, aristas y nodos, decisiones y caminos base.
- [ ] Resultados de ejecución de los 18 caminos base.
- [ ] Evidencias de confidencialidad y mediciones de rendimiento inferiores a 2 segundos, o reporte de incumplimientos.
- [ ] Informe consolidado y material breve para presentar la aplicación.

La cantidad exacta mínima de pruebas de caja negra del proyecto final y el formato impreso o manuscrito no quedan confirmados por la fotografía de la asignación. Los diez casos impresos y la práctica manuscrita de caja blanca correspondían a los talleres anteriores. Utilizar la plantilla y preparar un informe imprimible es una recomendación metodológica, no una nueva exigencia confirmada. No trasladar al proyecto de pacientes los requerimientos del sistema de asistencia ni del sistema RDJ.

### 11.4 Fuentes académicas de referencia

- Fotografías de la asignación de proyectos finales y del Proyecto 10 (3 de diciembre de 2026).
- TALLER-DE-SQA-PARA-REQUERIMIENTOSentrega.pdf.
- TallerExtensoReqViewUMSA.pdf.
- tallerdePruebasdeSoftwareenriquez.pdf.
- Prueba-de-caja-blanca.pdf.
- Plantilla de Documento de Testing_enriquez.docx (versión 0.1, 17/11/2026).

## 12. Registro de cambios

| Fecha | Commit / cambio | Tipo | Descripción |
|---|---|---|---|
| 08/12/2026 | `84c94af` | feat | Implementación inicial: RF1–RF4, acceso local y SQLite. |
| 08/12/2026 | `28f68ac` | fix | Hash PBKDF2 con sal y migración, SQLCipher, `secure_delete`, bloqueo en segundo plano, `FLAG_SECURE`, validaciones y límites. |
| 08/12/2026 | `c635dec`, `4309bbb` | docs / style | Primera versión de esta documentación. |
| 08/12/2026 | `446cbe6` | fix | Registro de errores de acceso seguro en compilaciones debug. |
| 09/12/2026 | `fix: open encrypted database on Android` | fix | DEF-01: `PRAGMA secure_delete` mediante `rawQuery`. `FLAG_SECURE` solo en compilaciones no depurables. |
| 09/12/2026 | `docs: add UML diagrams, traceability matrices and device evidence` | docs | Diagramas PlantUML, grafos McCabe, seis matrices CSV, capturas de ejecución y actualización de este informe. |

**Pendiente para la entrega:** recompilar el APK release tras DEF-01 y actualizar su hash; ejecutar CN-14 a CN-21 y SEG-01 a SEG-05 en el dispositivo; ejecutar los 18 caminos base; medir PERF-01 a PERF-04; cargar las matrices en ReqView y exportar desde allí.
