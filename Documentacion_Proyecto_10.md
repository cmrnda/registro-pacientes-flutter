# PROYECTO 10 — SISTEMA DE REGISTRO DE PACIENTES

**Universidad Mayor de San Andrés — Carrera de Informática**

**Asignatura:** Ingeniería III

**Tema:** Aseguramiento de calidad de software (QSA)

**Plataforma:** Android — Flutter / Dart

**Versión del software analizado:** 1.0.0+1, rama `main` — commit `1d169c2` (incluye la corrección DEF-01) más las pruebas y comentarios de McCabe agregados el 10/12/2026 (sección 12)

**Repositorio:** <https://github.com/cmrnda/registro-pacientes-flutter> (visibilidad pública autorizada)

**Fecha de corte:** 10 de diciembre de 2026

**Estado:** código y documentación sincronizados. En dispositivo Android físico (Huawei ELN-L03, Android 13) se ejecutaron los 30 casos de caja negra (30 PASS), las 5 comprobaciones de seguridad (5 PASS; en SEG-04 la grabación de pantalla no pudo verificarse porque el equipo no incluye `screenrecord`) y los 4 escenarios de rendimiento (20 repeticiones cada uno, todos < 2.000 ms). Los 18 caminos base de caja blanca se ejecutaron como pruebas unitarias (18/18 PASS). Defectos: DEF-01 corregido y DEF-02 abierto (menor, limitación de usabilidad).

**Artefactos de entrega en el repositorio:**

| Carpeta / archivo | Contenido |
|---|---|
| `Documentacion_Proyecto_10.md` | Este informe (requerimientos, casos de uso, clases, trazabilidad, pruebas, McCabe). |
| `docs/diagramas/*.puml` | Fuentes PlantUML: casos de uso, clases, secuencias de búsqueda y consulta, actividades y despliegue. |
| `docs/diagramas/drawio/` | Grafos de flujo de McCabe editables (`.drawio`) con SVG, PNG, PDF y cálculo de V(G). |
| `docs/diagramas/renders/` | Diagramas UML renderizados con PlantUML (SVG, PNG, PDF). |
| `test/`, `integration_test/` | Pruebas de caja blanca, valores límite y rendimiento. |
| `docs/pruebas/` | Resultados de seguridad, rendimiento, registros y el índice de evidencias. |
| `docs/trazabilidad/*.csv` | Seis matrices de trazabilidad listas para Excel o para importar en ReqView. |
| `docs/capturas/*.png` | Primera ejecución en Android (9/12/2026, sección 8.1). |
| `docs/capturas/ejecucion-completa/*.png` | Ejecución completa RF1–RF4 y RNF1 en Android (9–10/12/2026, sección 8.2): 30 capturas numeradas. |
| `docs/capturas/ejecucion-final/*.png` | Casos completados el 10/12/2026 y SEG-04 con APK release. |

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
- `flutter build apk --release` (10/12/2026, tras DEF-01) — finalizado correctamente en 77,6 s.
- APK generado: `build/app/outputs/flutter-apk/app-release.apk` (62,2 MB), firmado con la clave debug de Flutter (uso académico).
- SHA-256 del APK: `BAF3C7444C83799EC88377BE6511925BEEE8005F84632123D5CAD87F029CCFC2`.
- `flutter test --coverage` — 23 pruebas unitarias, 23 superadas (`docs/pruebas/logs/flutter_test.log`).
- 9–10/12/2026: ejecución en un dispositivo Android físico (sin SIM) de los 30 casos de caja negra y las comprobaciones de seguridad; prueba instrumentada de rendimiento; 23 pruebas unitarias de caja blanca y 39 de valores límite, todas superadas (secciones 6–8).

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

*Fuente PlantUML: `docs/diagramas/01_casos_de_uso.puml`. Secuencias complementarias: `03_secuencia_busqueda.puml` y `04_secuencia_consulta.puml`. El diagrama mostrado es el renderizado de esa fuente PlantUML. La inclusión indica que los flujos de consulta e historial reutilizan la búsqueda para seleccionar al paciente. El acceso es precondición de los cuatro casos principales.*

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

*Figura generada con PlantUML desde `docs/diagramas/02b_clases_nucleo.puml` (vista núcleo). La vista completa con todas las pantallas, `SearchPurpose` y multiplicidades está en `02_clases.puml` y en el Anexo B. Vista de clases relevantes para los requerimientos. Se omiten widgets reutilizables, clases de estado de formularios y tipos de Flutter por legibilidad. Los métodos de repositorio se presentan abreviados. Los IDs de las entidades son `int?` en Dart hasta que exista registro persistido; el vínculo de consulta a paciente es obligatorio (`int patientId`).*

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
- Datos sintéticos del diseño (en la ejecución real se usaron además María Fernanda Quispe Mamani, CI 7654321, y Juan Carlos Pérez Rojas, CI 1234567, también ficticios): paciente A: CI `1234567`, Ana Prueba, nacimiento 2000-01-01, teléfono `70000001`; paciente B: CI `7654321`, Bruno Ensayo, nacimiento 1999-05-10, teléfono `70000002`. Contraseña de prueba `Prueba123!` (solo entorno de prueba).
- Consulta A1: 2026-01-10, motivo «Motivo A1», diagnóstico «Diagnóstico A1», tratamiento «Tratamiento A1». A2: 2026-02-10 con textos A2. Ajustar las fechas si se ejecuta antes de ellas.
- Cada caso debe registrar resultado observado, estado PASS/FAIL/BLOQUEADO, evidencia y defecto si corresponde. La tabla siguiente contiene el diseño de cada caso y el resultado de su ejecución en dispositivo (9–10/12/2026).

### 6.2 Casos funcionales y de acceso

| ID | Req. | Entrada / acción (sesión abierta salvo acceso) | Resultado esperado | Estado |
|---|---|---|---|---|
| CN-01 | RF1 | Registrar A con datos válidos y CI aún no registrada | «Paciente registrado correctamente.»; A buscable | PASS (9/12) — `04-paciente-registrado.png` |
| CN-02 | RF1 | Registrar A nuevamente | «Ya existe un paciente con esa cédula.»; no duplicar | PASS (9/12) — `ejecucion-completa/10-paciente-ci-duplicada.png` |
| CN-03 | RF1 | CI `1234` con demás datos válidos | «Cédula de identidad inválida.» | PASS (9/12, CI `12`) — `ejecucion-completa/11-paciente-datos-invalidos.png` |
| CN-04 | RF1 | Nombre vacío; demás datos válidos y CI nueva | «Completa nombres y apellidos.» | PASS (10/12) |
| CN-05 | RF1 | Teléfono `123456`; demás datos válidos | «Teléfono inválido.» | PASS (10/12) |
| CN-06 | RF1 | Intentar guardar sin elegir nacimiento | «Selecciona la fecha de nacimiento.» | PASS (9/12, formulario vacío) — `ejecucion-completa/06-paciente-campos-obligatorios.png` |
| CN-07 | RF1 | CI `12345` y teléfono `1234567`; datos restantes válidos, CI nueva | Registro permitido (límites inferiores) | PASS (10/12) |
| CN-08 | RF2 | Buscar `1234567` con A existente | Mostrar A | PASS (9/12) — `05-busqueda-resultado.png` |
| CN-09 | RF2 | Buscar `Ana` | Mostrar A por coincidencia de nombre | PASS (9/12, `Fernanda`) — `ejecucion-completa/17-consulta-seleccionar-paciente.png`; ver DEF-02 |
| CN-10 | RF2 | Buscar `Prueba` | Mostrar A por apellido | PASS (9/12, `Quispe`) — `ejecucion-completa/15-busqueda-por-apellido.png` |
| CN-11 | RF2 | Buscar tres espacios | «Ingresa una cédula, nombre o apellido.» | PASS (9/12, campo vacío) — `ejecucion-completa/13-busqueda-vacia.png` |
| CN-12 | RF2 | Buscar `12` | «Cédula de búsqueda inválida.» | PASS (10/12) |
| CN-13 | RF2 | Buscar `SinCoincidenciaXYZ` (no registrada) | «No se encontraron pacientes.» | PASS (9/12, `Gutierrez`) — `ejecucion-completa/16-busqueda-sin-resultados.png` |
| CN-14 | RF3 | Seleccionar A, registrar A1 con datos completos | «Consulta registrada correctamente.»; aparece A1 | PASS (9/12) — `ejecucion-completa/21-consulta-formulario-completo.png`, `22-consulta-registrada.png` |
| CN-15 | RF3 | Seleccionar A, motivo vacío, demás válidos | «Ingresa el motivo de consulta.» | PASS (9/12, formulario vacío) — `ejecucion-completa/19-consulta-campos-obligatorios.png` |
| CN-16 | RF3 | Diagnóstico vacío, demás válidos | «Ingresa el diagnóstico.» | PASS (10/12) |
| CN-17 | RF3 | Tratamiento vacío, demás válidos | «Ingresa el tratamiento.» | PASS (10/12) |
| CN-18 | RF3 | Intentar seleccionar una fecha futura en selector | No debe permitir seleccionar un día posterior al actual | PASS (9/12) — `03-fecha-dialogo.png`, `ejecucion-completa/20-consulta-fecha-invalida.png` |
| CN-19 | RF4 | Con A1 y A2 registradas, consultar A | Mostrar A2 antes de A1 | PASS (9/12) — `ejecucion-completa/24-historial-consultas.png` |
| CN-20 | RF4 | Registrar B sin consultas; consultar B | «No hay consultas registradas.» | PASS (9/12) — `ejecucion-completa/25-historial-vacio.png` |
| CN-21 | RF4 | Cerrar app, abrir, desbloquear y consultar A | Persisten A1/A2; no aparecen consultas de otros pacientes | PASS (10/12) — `ejecucion-completa/29-historial-tras-reinicio.png` |
| CN-22 | RNF1 | Primer acceso, contraseña `1234567` y confirmación igual | «Usa al menos 8 caracteres.» | PASS (9/12, contraseña vacía) — `ejecucion-completa/02-contrasena-validacion.png` |
| CN-23 | RNF1 | Contraseña inicial y confirmación distintas | «Las contraseñas no coinciden.» | PASS (10/12) |
| CN-24 | RNF1 | Configurar `Prueba123!` y confirmarla | Abre menú de operaciones | PASS (9/12) — `02-menu-principal.png` |
| CN-25 | RNF1 | Tras cerrar sesión, introducir contraseña incorrecta | «Contraseña incorrecta.»; menú inaccesible | PASS (9/12) — `ejecucion-completa/27-acceso-contrasena-incorrecta.png` |
| CN-26 | RNF1 | Introducir contraseña correcta y después cerrar sesión | Menú al ingresar; pantalla de acceso al salir | PASS (9/12) — `ejecucion-completa/26-acceso-login.png` |
| CN-27 | RNF1 | Con sesión abierta, enviar la aplicación a segundo plano y volver | Pantalla de acceso; base cerrada y datos no visibles | PASS (10/12) — `ejecucion-completa/28-bloqueo-segundo-plano.png` |
| CN-28 | RNF1 | Intentar configurar una contraseña de 129 caracteres | «La contraseña no puede superar 128 caracteres.» | PASS (10/12) — el campo impide superar 128 caracteres; el mensaje del servicio se verifica en código |
| CN-29 | RF1 | Registrar nombres con caracteres no admitidos o más de 80 caracteres | Mensaje específico; no insertar paciente | PASS (10/12) |
| CN-30 | RF3 | Superar 500 caracteres en motivo o 1.000 en diagnóstico/tratamiento | «Uno de los textos supera la longitud permitida.»; no insertar consulta | PASS (10/12) — el campo impide superar 500; mensaje verificado por CB-C05 |

**Orden recomendado:** configurar acceso (CN-22–24 y CN-28), ejecutar RF1–4 en orden de dependencias, luego verificar persistencia y bloqueo de sesión (CN-21 y CN-25–27). Ejecutar CN-29–30 con datos sintéticos en una base controlada. Restaurar datos cuando un caso requiera un estado específico. CN-19 requiere registrar A2 adicionalmente a A1; CN-20 requiere B registrado.

### 6.3 Técnicas de diseño

- Partición de equivalencia: entradas válidas e inválidas, CI existente/no existente, consultas con/sin historial, contraseña correcta/incorrecta.
- Valores límite: CI 4/5/10/11 dígitos; teléfono 6/7/15/16 dígitos; nombres 79/80/81 caracteres; contraseña 7/8/128/129 caracteres; motivo 499/500/501; diagnóstico y tratamiento 999/1.000/1.001; fechas 1899/1900/hoy/mañana. Los valores no cubiertos explícitamente en CN pueden añadirse al ejecutar variantes con datos válidos restantes.
- Pruebas negativas de integridad: intentar duplicar CI y verificar que los registros existentes no se alteren.

### 6.4 Confidencialidad (RNF1)

| ID | Procedimiento | Criterio esperado | Estado |
|---|---|---|---|
| SEG-01 | Cerrar sesión y reiniciar app; intentar acceder sin contraseña | Pantalla de acceso; datos no visibles | PASS (10/12) — tras `am force-stop` y reapertura se muestra «Ingresa tu contraseña para acceder.» |
| SEG-02 | En dispositivo de prueba autorizado, obtener copia de `patients.db` mediante un entorno de depuración apropiado; intentar abrirla con SQLite sin clave | No se pueden consultar tablas ni datos sin clave SQLCipher | PASS (10/12) — sin cabecera SQLite ni texto legible; `sqlite3` responde «file is not a database» (`docs/pruebas/seguridad/SEG-02_resultado.txt`) |
| SEG-03 | Inspeccionar manifiesto, logs y registro de `FlutterSecureStorage` en dispositivo de prueba | Respaldo deshabilitado; sin datos médicos ni claves en logs; contraseña no almacenada en texto recuperable | PASS (10/12) — `allowBackup=false`, registro de `FlutterSecureStorage` cifrado, sin coincidencias en logcat (`SEG-03_resultado.txt`) |
| SEG-04 | Con el **APK release**, intentar captura de pantalla y observar miniatura de aplicaciones recientes en pantallas autenticadas | Android bloquea captura y contenido reciente mediante `FLAG_SECURE` | PASS (10/12) con release: ventana con `SECURE`, `screencap` rechazado (0 bytes), miniatura de recientes en blanco (`SEG-04_recientes_release.png`). Grabación no verificada: el equipo no incluye `screenrecord` (`SEG-04_resultado.txt`) |
| SEG-05 | Abrir sesión, enviar la app a segundo plano y volver | La sesión se bloquea y requiere nuevamente la contraseña | PASS (10/12) — `ejecucion-completa/28-bloqueo-segundo-plano.png` |

**Observación de seguridad del código:** `AuthService` ya no guarda la contraseña en texto recuperable. Almacena sal aleatoria, verificador PBKDF2-HMAC-SHA256 (100.000 iteraciones), parámetros de derivación y `dbKey` dentro de `FlutterSecureStorage`; la derivación se ejecuta en un isolate para no bloquear la interfaz. Existe migración del registro heredado después de una autenticación correcta. La base usa SQLCipher y `secure_delete`; Android deshabilita respaldo, aplica `FLAG_SECURE` y la sesión se bloquea al pasar a estado `paused` o `hidden`. No existe límite de intentos ni temporizador de inactividad mientras la app permanece visible. SEG-01–05 se ejecutaron con resultado PASS; queda sin verificación empírica la grabación de pantalla y no hay límite de intentos de acceso. El software es académico y no está validado para datos clínicos reales.

### 6.5 Rendimiento (RNF2)

Protocolo ejecutado: base de prueba con 1.020 pacientes y 5.020 consultas ficticias, cargada por la propia prueba instrumentada (no es una funcionalidad del producto); 20 repeticiones de cada operación con la base ya abierta (medición en caliente), tiempo en milisegundos desde la pulsación hasta el resultado visible; se registran mínimo, máximo, promedio, mediana y percentil 95, y se acepta solo si todas las mediciones son < 2.000 ms. **No se realizó una medición separada en frío** (primera operación tras abrir la aplicación); la primera repetición de cada escenario se incluye en los datos sin tratamiento especial. Tamaños y repeticiones son decisiones del equipo, no exigencias del docente.

| ID | Operación | Condición | Criterio | Resultado |
|---|---|---|---|---|
| PERF-01 | Registrar paciente | CI diferente por repetición | < 2.000 ms | PASS — interfaz máx. 135,8 ms |
| PERF-02 | Buscar paciente | CI exacta y nombre parcial alternados | < 2.000 ms | PASS — interfaz máx. 132,5 ms |
| PERF-03 | Registrar consulta | Paciente existente, datos válidos | < 2.000 ms | PASS — interfaz máx. 119,4 ms |
| PERF-04 | Consultar historial | Paciente con 50 consultas | < 2.000 ms | PASS — interfaz máx. 142,1 ms |

**Ejecución (10/12/2026).** Prueba instrumentada `integration_test/rnf2_rendimiento_test.dart` en modo *profile* sobre el Huawei ELN-L03, con una base cifrada de prueba de 1.020 pacientes y 5.020 consultas ficticias, 20 repeticiones por escenario. Se midió el tiempo del servicio (llamada directa) y el tiempo en la interfaz (desde la pulsación hasta que el resultado es visible).

| Escenario | n | Mín (ms) | Máx (ms) | Promedio (ms) | Mediana (ms) | P95 (ms) | Estado |
|---|---:|---:|---:|---:|---:|---:|---|
| PERF-01 servicio | 20 | 7,1 | 35,4 | 13,3 | 10,8 | 23,0 | PASS |
| PERF-02 servicio | 20 | 1,4 | 63,4 | 21,9 | 15,6 | 59,7 | PASS |
| PERF-03 servicio | 20 | 5,9 | 30,3 | 14,8 | 10,3 | 30,2 | PASS |
| PERF-04 servicio | 20 | 5,2 | 38,2 | 15,0 | 10,4 | 37,3 | PASS |
| PERF-01 interfaz | 20 | 69,5 | 135,8 | 95,9 | 91,1 | 118,7 | PASS |
| PERF-02 interfaz | 20 | 38,2 | 132,5 | 78,9 | 79,6 | 119,4 | PASS |
| PERF-03 interfaz | 20 | 80,5 | 119,4 | 96,4 | 93,4 | 119,1 | PASS |
| PERF-04 interfaz | 20 | 64,6 | 142,1 | 118,7 | 118,3 | 137,1 | PASS |

Datos: `docs/pruebas/rendimiento/rnf2_mediciones.csv` (160 mediciones), `rnf2_resumen.csv`, `rnf2_datos_crudos.json`, gráfico `rnf2_grafico.png` y registro `docs/pruebas/logs/rnf2_flutter_drive.log`. Limitaciones: un solo dispositivo; modo *profile* (no release); no incluye el inicio de sesión (PBKDF2), que no forma parte de RF1–RF4.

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

Estado: CB-B01–CB-B07 ejecutados como pruebas unitarias (`test/caja_blanca/search_patients_test.dart`), 7/7 PASS. El caso adicional de CI válida sin coincidencias es útil, pero no aumenta la base independiente de siete.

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

Estado: CB-C01–CB-C11 ejecutados como pruebas unitarias (`test/caja_blanca/register_consultation_test.dart`), 11/11 PASS; CB-C11 usa un doble que lanza `DatabaseException`.

### 7.4 Resumen de McCabe

| Módulo | Nodos | Aristas | V(G) | Caminos diseñados | Caminos ejecutados |
|---|---:|---:|---:|---:|---:|
| Búsqueda de pacientes | 16 | 21 | 7 | 7 | 7 |
| Registro de consultas | 20 | 29 | 11 | 11 | 11 |

Los métodos `searchPatients` y `registerConsultation` llevan comentarios en el código fuente con el número de nodo de cada línea y, al final de cada archivo, la explicación del algoritmo, el cálculo de V(G) y los caminos base (sin alterar la numeración de líneas usada en los grafos). V(G) se verificó por los tres métodos (regiones, E − N + 2 y P + 1) en `docs/diagramas/drawio/*_calculo.json`; grafos editables en `docs/diagramas/drawio/08_mccabe_busqueda.drawio` y `09_mccabe_consulta.drawio` (exportados a SVG, PNG y PDF). Cobertura (lcov, `docs/pruebas/logs/lcov.info`): líneas de `searchPatients` 10/10 y de `registerConsultation` 16/16 (100 %); caminos base 18/18 (100 %); decisiones: ambas salidas de cada decisión ejercitadas. A nivel de archivo, `patient_service.dart` 48,6 % y `consultation_service.dart` 85 % de líneas, porque `registerPatient` y `getPatientHistory` no forman parte del análisis estructural. El valor de McCabe tampoco garantiza ausencia de defectos.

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

### 8.2 Ejecución completa en dispositivo Android (9–10 de diciembre de 2026)

Entorno: Huawei ELN-L03 (Android 13, API 33), pantalla 1200×2000, interfaz en español, sin SIM; compilación **debug** del commit `1d169c2` (sin `FLAG_SECURE`, ver OBS-01), instalada desde cero (base nueva). Interacción mediante ADB (`input tap/text`, `uiautomator dump`) y capturas con `screencap`. Datos ficticios: María Fernanda Quispe Mamani (CI 7654321, 15/03/1990, tel. 71234567), Pedro Luis Rojas Vargas (CI 8899001, 01/01/1985, tel. 76543210), Juan Carlos Quispe Rojas (CI 5566778, 20/07/2001, tel. 69876543). Contraseña de prueba de 12 caracteres (clase válida). Las capturas están en `docs/capturas/ejecucion-completa/`.

| ID | Resultado observado | Estado | Evidencia |
|---|---|---|---|
| CN-22 (variante) | Primer acceso con ambos campos vacíos: «Usa al menos 8 caracteres.» | PASS | `01-crear-contrasena.png`, `02-contrasena-validacion.png` |
| CN-24 | Contraseña válida y confirmación iguales; se abre el menú con las cuatro operaciones. | PASS | `03-contrasena-llena.png`, `04-menu-principal.png` |
| CN-06 (variante) | Guardar paciente con el formulario vacío: «Selecciona la fecha de nacimiento.» (la validación informa un error por envío). | PASS | `05-registrar-paciente.png`, `06-paciente-campos-obligatorios.png` |
| CN-01 | Registro de María Fernanda Quispe Mamani: «Paciente registrado correctamente.» | PASS | `07-fecha-nacimiento.png`, `08-paciente-formulario-completo.png`, `09-paciente-registrado.png` |
| CN-02 | Registrar otro paciente con CI 7654321: «Ya existe un paciente con esa cédula.»; no se inserta. | PASS | `10-paciente-ci-duplicada.png` |
| CN-03 (variante) | CI `12` y teléfono `123`: «Cédula de identidad inválida.» (primera validación que falla). | PASS | `11-paciente-datos-invalidos.png` |
| — | Corrección a CI 8899001 / tel. 76543210 y registro del tercer paciente: ambos registrados. | PASS | (mensaje verificado con `uiautomator`) |
| CN-11 (variante) | Búsqueda con campo vacío: «Ingresa una cédula, nombre o apellido.» | PASS | `12-buscar-paciente.png`, `13-busqueda-vacia.png` |
| CN-08 | Búsqueda por CI `7654321`: lista a María Fernanda. | PASS | `14-busqueda-por-cedula.png` |
| CN-10 | Búsqueda por apellido `Quispe`: lista dos pacientes. | PASS | `15-busqueda-por-apellido.png` |
| CN-13 | Búsqueda `Gutierrez`: «No se encontraron pacientes.» | PASS | `16-busqueda-sin-resultados.png` |
| CN-09 | Búsqueda por nombre `Fernanda` al seleccionar paciente de consulta: lista a María Fernanda. | PASS | `17-consulta-seleccionar-paciente.png` |
| CN-15 (variante) | Guardar consulta con todos los textos vacíos: «Ingresa el motivo de consulta.» | PASS | `18-consulta-formulario.png`, `19-consulta-campos-obligatorios.png` |
| CN-18 | Escribir 20/12/2027 en el selector de fecha de consulta: «Fuera del periodo válido.»; no se acepta. | PASS | `20-consulta-fecha-invalida.png` |
| CN-14 | Consulta del 10/11/2026 (motivo, diagnóstico y tratamiento completos): «Consulta registrada correctamente.» Se registró una segunda consulta con fecha 09/12/2026. | PASS | `21-consulta-formulario-completo.png`, `22-consulta-registrada.png` |
| CN-19 | Historial de María Fernanda: 09/12/2026 aparece antes que 10/11/2026. | PASS | `23-historial-seleccionar-paciente.png`, `24-historial-consultas.png` |
| CN-20 | Historial de Juan Carlos (sin consultas): «No hay consultas registradas.» | PASS | `25-historial-vacio.png` |
| CN-26 | Cerrar sesión muestra «Ingresa tu contraseña para acceder.»; con la contraseña correcta se vuelve al menú. | PASS | `26-acceso-login.png` |
| CN-25 | Contraseña incorrecta: «Contraseña incorrecta.»; el menú no se abre. | PASS | `27-acceso-contrasena-incorrecta.png` |
| CN-27 / SEG-05 | Con sesión abierta, botón Inicio y reapertura: se muestra la pantalla de acceso con el campo vacío. | PASS | `28-bloqueo-segundo-plano.png` |
| CN-21 / SEG-01 | `am force-stop`, reapertura (pide contraseña), ingreso y consulta del historial: las dos consultas persisten y solo aparecen las de la paciente. | PASS | `29-historial-tras-reinicio.png` |
| DEF-02 | Búsqueda `Maria` (sin tilde) no encuentra a «María Fernanda». | Hallazgo: DEF-02 (menor, usabilidad; no incumple RF2) | `30-hallazgo-busqueda-sin-tilde.png` |

### 8.4 Ejecución final en dispositivo Android (10 de diciembre de 2026)

Entorno: Huawei ELN-L03, Android 13, compilación debug (SEG-04 con release); datos ficticios.

| ID | Resultado observado | Estado | Evidencia |
|---|---|---|---|
| CN-04 | Nombre vacío con los demás datos válidos: «Completa nombres y apellidos.»; no se registra. | PASS | `ejecucion-final/CN-04_nombre_vacio.png` |
| CN-05 | Teléfono `123456`: «Teléfono inválido.»; no se registra. | PASS | `ejecucion-final/CN-05_telefono_invalido.png` |
| CN-07 | CI `12345` y teléfono `1234567` (límites inferiores): «Paciente registrado correctamente.»; la búsqueda por `12345` lo encuentra. | PASS | `ejecucion-final/CN-07_*.png` |
| CN-12 | Búsqueda `12`: «Cédula de búsqueda inválida.». | PASS | `ejecucion-final/CN-12_busqueda_ci_invalida.png` |
| CN-16 | Diagnóstico vacío: «Ingresa el diagnóstico.»; no se guarda. | PASS | `ejecucion-final/CN-16_diagnostico_vacio.png` |
| CN-17 | Tratamiento vacío: «Ingresa el tratamiento.»; no se guarda. | PASS | `ejecucion-final/CN-17_tratamiento_vacio.png` |
| CN-23 | Contraseña y confirmación distintas: «Las contraseñas no coinciden.». | PASS | `ejecucion-final/CN-23_contrasenas_no_coinciden.png` |
| CN-28 | Al escribir 129 caracteres el campo se detiene en 128 (contador 128/128). Con 129 caracteres el servicio responde «La contraseña no puede superar 128 caracteres.» (prueba de valores límite). | PASS | `ejecucion-final/CN-28_contrasena_limite_128.png`, `valores_limite_test.log` |
| CN-29 | Nombre `Ana@`: «Nombres y apellidos solo admiten letras, espacios, guiones y apóstrofes.»; al escribir 81 caracteres el campo se detiene en 80. | PASS | `ejecucion-final/CN-29a_*.png`, `CN-29b_*.png` |
| CN-30 | Al escribir 501 caracteres en motivo el campo se detiene en 500. Con 501 el servicio responde «Uno de los textos supera la longitud permitida.» (CB-C05 y valores límite). | PASS | `ejecucion-final/CN-30_motivo_limite_500.png`, `valores_limite_test.log` |
| SEG-04 | APK release: ventana con `FLAG_SECURE`; `screencap` rechazado (archivo de 0 bytes); miniatura de recientes en blanco. | PASS | `ejecucion-final/SEG-04_recientes_release.png` |

### 8.3 Defectos

| ID | Requisito | Descripción | Reproducción | Severidad | Estado |
|---|---|---|---|---|---|
| DEF-01 | RNF1 (bloquea RF1–RF4) | En Android, la apertura de la base cifrada fallaba y la pantalla de acceso mostraba «No se pudo abrir el acceso seguro.». `onConfigure` ejecutaba `PRAGMA secure_delete = ON` con `execute`; ese PRAGMA devuelve una fila y el controlador de Android solo admite sentencias que devuelven filas mediante `query`/`rawQuery`. | Instalar build anterior, configurar contraseña. | Crítica | Corregido: se usa `rawQuery`. Verificado por la ejecución de 8.1. |
| DEF-02 | RF2 | La búsqueda distingue vocales acentuadas: `Maria` no encuentra a «María». `PatientRepository.searchPatients` usa `LIKE` con `COLLATE NOCASE`, que solo ignora mayúsculas ASCII y no normaliza tildes. | Registrar «María Fernanda»; buscar `Maria`. Resultado: «No se encontraron pacientes.» | Menor | Abierto, clasificado como limitación de usabilidad: ningún criterio de aceptación de RF2 exige búsqueda insensible a tildes. Posible corrección: guardar y comparar una versión normalizada sin tildes del nombre/apellido. No se modificó el código para no alterar los grafos de McCabe ya documentados sin acuerdo. |
| OBS-01 | RNF1 | `FLAG_SECURE` impedía obtener capturas de evidencia en la compilación de pruebas. | — | Observación | `MainActivity` aplica `FLAG_SECURE` solo si la app no es depurable; el APK release mantiene la protección. Verificado con SEG-04 (PASS). |

**Estado actual:** 30 casos funcionales/de acceso, 5 comprobaciones de seguridad, 4 escenarios de rendimiento y 18 casos de caminos base diseñados. Ejecutados en dispositivo con resultado PASS: CN-01–03, CN-06, CN-08–11, CN-13–15, CN-18–22, CN-24–27, SEG-01 y SEG-05 (CN-03, CN-06, CN-11, CN-15 y CN-22 con variantes de la misma clase de equivalencia, indicadas en 8.2). El 10/12/2026 se completaron CN-04, CN-05, CN-07, CN-12, CN-16, CN-17, CN-23 y CN-28–30 (PASS, capturas en `docs/capturas/ejecucion-final/`), SEG-02–04 (PASS), los 18 caminos base (PASS) y PERF-01–04 (PASS). Totales: 30/30 CN, 5/5 SEG, 4/4 PERF, 18/18 CB; sin casos bloqueados ni sin ejecutar. Defectos: DEF-01 (crítico, corregido) y DEF-02 (menor, abierto).

## 9. Preparación de la presentación del software (30 %)

1. Abrir la app en Android e ingresar con contraseña de prueba.
2. Registrar paciente A y mostrar confirmación.
3. Buscar por CI y nombre; demostrar una búsqueda sin coincidencias.
4. Registrar consulta para A e intentar guardar otra con campo vacío.
5. Consultar el historial; mostrar que se conserva después de reiniciar.
6. Cerrar sesión y comprobar acceso denegado con contraseña incorrecta.
7. Presentar la matriz de trazabilidad, los grafos de McCabe y las evidencias reales una vez ejecutadas las pruebas.

## 10. Conclusiones y pendientes

La revisión del código final (commit `1d169c2`, que incluye la corrección DEF-01, sin cambios funcionales posteriores) muestra implementaciones de RF1–RF4 y mecanismos orientados a RNF1/RNF2. La arquitectura permite seguir los requisitos hasta clases y métodos concretos. Tras las validaciones añadidas, los dos módulos exigidos tienen complejidad ciclomática 7 y 11 bajo la convención declarada. `flutter analyze` terminó sin problemas y el APK release fue generado correctamente; esto verifica análisis y compilación, no funcionamiento en dispositivo. La ejecución en un dispositivo Android físico confirmó el acceso, el registro y la búsqueda de pacientes, y permitió detectar y corregir el defecto DEF-01. La ejecución completa del 9–10/12/2026 confirmó en dispositivo el registro de consultas, el historial ordenado, la persistencia tras reinicio y el bloqueo de sesión, y detectó el defecto menor DEF-02 (búsqueda sensible a tildes). Finalmente se verificaron el cifrado de la base (SEG-02), `FLAG_SECURE` en release (SEG-04), los 18 caminos base y RNF2, con todos los tiempos muy por debajo de 2.000 ms.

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

**Estado:** completado el 10/12/2026. Proyecto nativo `docs/trazabilidad/reqview/Proyecto10_RegistroPacientes.reqw` (ID `PROY10`, formato ReqView 2.20), abierto y verificado en ReqView 2.22.5. Contiene 4 documentos y 85 elementos: **REQ** (6 requerimientos), **UC** (6 casos de uso), **CLS** (16 clases) y **TESTS** (57 casos de prueba), con 107 enlaces: 12 de satisfacción (UC → REQ), 38 de implementación (CLS → UC) y 57 de verificación (TESTS → REQ). Cada documento tiene una vista «Trazabilidad» con columnas de enlaces directos e inversos: por ejemplo, en REQ se ve qué casos de uso satisfacen cada requerimiento y qué pruebas lo verifican, y en UC qué requerimiento satisface y qué clases lo implementan. Todos los requerimientos tienen al menos un caso de uso y una prueba asociados. El archivo se genera con `docs/entrega_fuentes/generar_reqw.py` a partir de las matrices CSV, porque la versión gratuita de ReqView no permite importar CSV, Excel ni ReqIF; la vista gráfica de trazabilidad y la exportación a XLSX/PDF también requieren el plan de pago, por lo que las matrices exportadas se generaron aparte (`03_Trazabilidad/`).

![ReqView — requerimientos con casos de uso que los satisfacen y pruebas que los verifican](docs/capturas/reqview/RV-01_requerimientos_trazabilidad.png)

![ReqView — casos de uso con requerimientos satisfechos y clases que los implementan](docs/capturas/reqview/RV-02_casos_de_uso_trazabilidad.png)

![ReqView — clases y casos de uso que implementan](docs/capturas/reqview/RV-03_clases_trazabilidad.png)

![ReqView — casos de prueba con estado y requerimiento verificado](docs/capturas/reqview/RV-04_casos_de_prueba_verificacion.png)

Objetivo metodológico: proyecto de ReqView con documentos o secciones para requerimientos funcionales/no funcionales, casos de uso, clases y casos de prueba. Conservar los identificadores originales RF1–RF4 y RNF1–RNF2 como identificadores visibles o referencias, sin inventar requisitos. Vincular cada requisito con los casos de uso que lo satisfacen, cada caso de uso con las clases correspondientes y los casos de prueba con los requisitos verificados. Generar las vistas o matrices de requisitos–casos de uso, casos de uso–clases, requisitos–clases y requisitos–pruebas. Verificar que no existan requisitos sin cobertura. 

### 11.2 Registro individual de prueba según plantilla docente

Cada caso ejecutado se registra individualmente en el **Documento de testing** (`Entrega_Proyecto10/02_Testing/`), con los campos de la plantilla del docente y la captura de evidencia. Ejemplo:

| Campo | Contenido |
|---|---|
| Identificador | CN-08 |
| Descripción | Búsqueda de paciente por CI existente |
| Requerimiento | RF2 |
| Precondiciones | Sesión abierta; paciente previamente registrado |
| Datos de entrada | CI 7654321 |
| Pasos | 1. Abrir «Buscar paciente». 2. Introducir la CI. 3. Pulsar «Buscar». |
| Resultado esperado | Se muestra el paciente correspondiente a la CI. |
| Resultado obtenido | Se muestra María Fernanda Quispe Mamani (CI 7654321). |
| Estado | PASS |
| Evidencias | `ejecucion-completa/14-busqueda-por-cedula.png` |

### 11.2.1 Valores límite

Siguiendo el taller de caja negra (valor anterior, igual y posterior a cada límite), `test/caja_negra/valores_limite_test.dart` agrupa los límites en pruebas parametrizadas sobre los servicios reales: 39 pruebas, 39 PASS (`docs/pruebas/logs/valores_limite_test.log`).

| Campo | Valores probados | Aceptados | Rechazados |
|---|---|---|---|
| CI (registro) | 4, 5, 6, 9, 10, 11 dígitos | 5, 6, 9, 10 | 4, 11 |
| CI (búsqueda) | 4, 5, 10, 11 dígitos | 5, 10 | 4, 11 |
| Teléfono | 6, 7, 8, 14, 15, 16 dígitos | 7, 8, 14, 15 | 6, 16 |
| Nombres / apellidos | 79, 80, 81 caracteres | 79, 80 | 81 |
| Contraseña mínima | 7, 8, 9 caracteres | 8, 9 | 7 |
| Contraseña máxima | 127, 128, 129 caracteres | 127, 128 | 129 («La contraseña no puede superar 128 caracteres.») |
| Motivo | 499, 500, 501 caracteres | 499, 500 | 501 («Uno de los textos supera la longitud permitida.») |
| Diagnóstico / tratamiento | 999, 1000, 1001 caracteres | 999, 1000 | 1001 |

En la interfaz, los campos limitan la escritura (`maxLength`), por lo que en el dispositivo el valor posterior al límite no puede introducirse (CN-28, CN-29b, CN-30: el campo se detiene en 128, 80 y 500). El mensaje del servicio para el valor posterior se verifica con las pruebas anteriores. Ambas observaciones forman el resultado de CN-28 y CN-30.

### 11.3 Lista de verificación para la defensa

- [x] Código y versión identificados; repositorio sincronizado, sin datos médicos reales ni secretos detectados.
- [x] APK release recompilado tras DEF-01 (10/12/2026) y hash registrado.
- [x] Aplicación ejecutada en Android físico: RF1–RF4 y RNF1 demostrados con evidencias.
- [x] Matrices de trazabilidad (CSV, XLSX, PDF) y diagramas de casos de uso y clases concordantes con el código.
- [x] Proyecto nativo de ReqView con enlaces de trazabilidad (85 elementos, 107 enlaces) y capturas.
- [x] Documento de testing según la plantilla del docente, con 57 casos ejecutados, resultados y evidencias.
- [x] Dos análisis de McCabe con grafo, tres métodos de cálculo, caminos base y comentarios en el código.
- [x] 18 caminos base ejecutados (18/18 PASS) y 39 pruebas de valores límite (39/39 PASS).
- [x] Evidencias de confidencialidad (SEG-01–05) y rendimiento (máximo 142,1 ms < 2.000 ms).
- [x] Informe consolidado, presentación, guion y guía de demostración.
- [ ] Nombres y matrículas de los integrantes en las portadas.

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
| 10/12/2026 | sin commit | test / docs | Pruebas unitarias de caja blanca (23), prueba instrumentada RNF2, casos CN pendientes, SEG-02–04, grafos draw.io, vista núcleo de clases y entregables finales. Sin cambios en código de producción. |

**Pendiente para la entrega:** completar en la carátula los datos de los integrantes.
