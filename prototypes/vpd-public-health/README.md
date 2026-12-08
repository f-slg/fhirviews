# FHIR Public Health Lab · Ecuador

**Propuesta de investigación y prototipo R Shiny | v0.1.0 experimental**

> Todos los registros son sintéticos. No es un producto oficial de MSP, OPS, HISP/DHIS2 ni HL7 Helios. No introducir datos personales. No se conecta a sistemas institucionales.

## Resumen ejecutivo

VPD-SMART aborda la vigilancia de enfermedades prevenibles por vacunación sobre DHIS2 Tracker. La propuesta conserva las funciones operativas de la plataforma nacional y estudia una capa de interoperabilidad FHIR R4 y analítica reproducible mediante fhirviews. Helios se usa como referencia conceptual para Query & Response, Bulk Data y colaboración técnica, no como software ni como certificación. El objetivo es probar si un mismo contrato analítico puede reutilizarse con distintos orígenes y reducir transformaciones ad hoc sin perder semántica epidemiológica.

## Cómo ejecutar

Requiere R >= 4.2 (y dependencias de sistema para V8 si no hay binarios). Desde una terminal:

```bash
git clone --branch prototype/vpd-public-health --single-branch https://github.com/f-slg/fhirviews.git
cd fhirviews
Rscript -e 'install.packages(c("pak","shiny","bslib","DT","DBI","duckdb"))'
Rscript -e 'pak::local_install(".")'
Rscript -e 'setwd("prototypes/vpd-public-health"); shiny::runApp(".", launch.browser=TRUE)'
```

El paquete local es el de la rama experimental (basada en 0.5.0.9003); no requiere servidor FHIR ni DHIS2. Si se ejecuta desde RStudio, abrir app.R con el directorio de trabajo del prototipo. Para pruebas:

```bash
Rscript -e 'setwd("prototypes/vpd-public-health"); source("tests/smoke.R")'
```

[Presentación HTML](presentation.html) (descargar el archivo y abrirlo en el navegador). El prototipo no se ha ejecutado en este entorno de autoría; las pruebas son criterios reproducibles para validarlo localmente.

## Arquitectura

```mermaid
flowchart LR
  A[Tracker / VPD-SMART] --> B[Adaptador de metadatos]
  L[LIS / HCE] --> B
  B --> C[FHIR R4 / repositorio autorizado]
  C --> D[fhirviews / ViewDefinition]
  D --> E[DuckDB / tablas]
  E --> F[Shiny / indicadores]
  G[Helios: patrones de intercambio] -.-> B
  E -.-> H[geoecu + pobecu: extensión futura]
```

En la demo, A y B son simulaciones locales; C son archivos NDJSON efímeros, no un servidor. D y E invocan las bibliotecas reales. No existe llamada HTTP a DHIS2, sincronización ni intercambio institucional. La opción SQL → FHIR de fhirviews es una capacidad del paquete, no el constructor utilizado en esta demo: el mapeo local crea listas R y serializa los recursos con jsonlite.

## Funcionalidades

- Sala situacional: 240 casos reproducibles de sarampión, rubéola y PFA en las 24 provincias; filtros, tendencia por semana ISO, distribución territorial, clasificación y exportación CSV/NDJSON.
- Registro e investigación: creación de casos ficticios y modificación manual de investigación, antecedente vacunal, resultado y clasificación; cambios en memoria por sesión.
- Interoperabilidad: inspección de payload Tracker ilustrativo, Bundle FHIR y ViewDefinition; reconciliación 1 caso = 1 Condition = 1 fila analítica.
- Calidad: fechas, ausencia de investigación, laboratorio y antecedentes; agregación real por provincia y evento en DuckDB.
- Estudio: arquitectura, decisiones, límites y presentación navegable sin dependencias web.

## Contrato de datos ilustrativo

| Variable del caso | FHIR R4 demo | Consideraciones |
|---|---|---|
| case_id | Condition.id | Identificador del caso, diferente de Patient.id |
| persona | Condition.subject → Patient | Un paciente por caso solo en demo |
| edad / sexo | Patient.extension / gender | Edad a inicio; fecha de nacimiento aproximada sintética |
| evento | Condition.code | CodeSystem local; no afirmar equivalencia SNOMED/LOINC |
| inicio | Condition.onsetDateTime | Fecha con precisión de día |
| notificación | Condition.recordedDate | Proxy didáctico; perfil real requiere semántica explícita |
| provincia | Condition.extension | Reemplazar por ubicación/código territorial validado |
| investigación | Condition.extension | Fecha, no estado de flujo completo |
| clasificación | Condition.extension + verificationStatus | Mapeo ilustrativo; PFA no equivale a polio |
| antecedente vacunal | extensión local; Immunization si documentada | No inferir vacunación de la ausencia de recurso |
| laboratorio | Specimen → Observation → DiagnosticReport | Códigos y resultados ficticios; ausencia = pendiente en demo |

Los perfiles, extensiones y códigos locales no están registrados ni validados por un servidor FHIR; example.invalid señala que son placeholders. En producción se requieren StructureDefinition, ValueSet, ConceptMap, invariantes y validación por perfil. No usar este Bundle como notificación oficial.

## Indicadores

| Métrica | Regla |
|---|---|
| Notificaciones | Número de casos únicos en filtros |
| Confirmados | Clasificación explícita simulada |
| Investigación oportuna | 100 × casos con diferencia investigación-notificación entre 0 y 2 días / todos los notificados |
| Antecedente conocido | 100 × Documentada o Sin dosis / todos los notificados |
| Laboratorio completo | 100 × resultado diferente de Pendiente / todos los notificados |
| Incidencia | No calculada: requiere población, período y geografía homologados |

El plazo de dos días es ilustrativo, no un indicador normativo verificado. La semana ISO no reemplaza el calendario epidemiológico oficial. Un resultado positivo no es una regla universal de confirmación. Los casos sintéticos no reproducen incidencia, distribución ni frecuencia clínica reales.

## Valor e hipótesis de investigación

**Aporte de fhirviews:** acceso FHIR y Bulk Data, FHIRPath, ViewDefinition, extracción reproducible y ejecución por lotes; transforma recursos en un conjunto de tablas explícito y auditable. Las vistas pueden versionarse y reutilizarse entre instituciones con perfiles compatibles. DuckDB facilita agregación local; geoecu y pobecu permitirían enriquecer geografía y denominadores después de validar códigos, años y límites. No se implementan todavía estos dos paquetes en la app.

**Hipótesis:** una arquitectura FHIR + SQL on FHIR mejora la portabilidad y reproducibilidad de la analítica VPD respecto a ETL específicos de Tracker sin perder información relevante; no se da por demostrada.

### Evaluación propuesta

Comparar extracción nativa DHIS2 Tracker frente a Tracker → FHIR → fhirviews con idéntico dataset, hardware, versiones y reglas. Probar 1k, 10k y 100k casos (ampliar generador para el último), repeticiones y calentamiento; registrar tiempo, memoria pico, integridad de claves, completitud, concordancia de indicadores y proporción de campos mapeados. Usar fixtures con múltiples muestras, actualizaciones tardías, duplicados, referencias faltantes y casos por paciente. La meta de reconciliación para el alcance definido es cero pérdidas y duplicaciones; no sustituye validación semántica.

### Camino a producción

1. Obtener autorización y exportación de metadatos VPD-SMART (UIDs, stages, optionSets, orgUnits, identificadores, permisos y versión).
2. Definir fuente de verdad por variable y mapa semántico, perfiles locales y validación FHIR R4; decidir si se emplea QuestionnaireResponse o recursos clínicos, o ambos, sin perder datos.
3. Implementar adaptador incremental con idempotencia, reconciliación, reintentos, registros de auditoría y control de versiones; probar en sandbox.
4. Incorporar SMART Backend Services, API Gateway, gestión de secretos, RBAC, minimización, retención y evaluación de impacto de protección de datos con MSP.
5. Validar indicadores nacionales/OPS, homologar códigos geoecu/pobecu, probar casos reales únicamente en entorno autorizado.
6. Conectatón externa y evaluación de patrones Helios; publicar resultados reproducibles, no afirmar respaldo oficial ni certificación.

## Estructura

- app.R: UI y servidor Shiny
- R/model.R: generación, mapeo, vistas y calidad
- tests/smoke.R: pruebas de integridad y transformación
- presentation.html: presentación para estudio

## Referencias

- [DHIS2 FHIR](https://dhis2.org/integration/fhir/)
- [DHIS2 v42](https://dhis2.org/releases/version-42/)
- [OPS VPD-SMART](https://www.paho.org/es/eventos/vpd-smart-estado-implementacion-paises-actualizacion-dhis2-v42-nuevas-funcionalidades)
- [HL7 FHIR R4](https://hl7.org/fhir/R4/)
- [Helios](https://www.hl7.org/helios/)
- [Helios Query and Response](https://hl7.org/fhir/us/ph-query/)
- [SQL on FHIR](https://sql-on-fhir.org/)
- [fhirviews](https://f-slg.github.io/fhirviews/)

Propuesta académica de Fabricio Salas Guerrero; código experimental en rama separada, sujeto a revisión técnica.