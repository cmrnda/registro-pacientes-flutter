# Importación en ReqView 2.22.5 (instalado localmente)

Estado: **pendiente de verificación manual**. Los archivos están preparados, pero el proyecto ReqView no se creó ni se abrió desde la automatización, por lo que no se declara completo.

1. ReqView → *File › New Project* → nombre `Proyecto10_RegistroPacientes`.
2. *File › Import › CSV* → `REQ_requerimientos.csv` como documento **REQ** (mapear ID, Heading, Text, Type).
3. Repetir con `UC_casos_de_uso.csv` (documento **UC**) y `TST_casos_de_prueba.csv` (documento **TESTS**).
4. Crear enlaces: columna *Satisfies* (UC → REQ) y *Verifies* (TESTS → REQ) mediante *Edit › Link* o importación de enlaces.
5. Vista de trazabilidad: *View › Traceability* y comprobar que no haya requerimientos sin cobertura.
6. *File › Export › XLSX / PDF* y guardar en `Entrega_Proyecto10/03_Trazabilidad/`.

Las matrices equivalentes ya exportadas (CSV, XLSX y PDF) están en `03_Trazabilidad/`.
