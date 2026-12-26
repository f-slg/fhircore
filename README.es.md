# fhircore

**Núcleo versionado de metadatos, identidad y trazabilidad para interoperabilidad sanitaria en R.**

[Documentación completa (English)](README.md) · [Arquitectura](docs/adr/0001-shared-core.md) · [Inventario de modelos](docs/MODEL-INVENTORY.md) · [Verificación institucional](docs/INSTITUTIONAL-QA.md) · [Seguridad](SECURITY.md)

Esta documentación describe el candidato de desarrollo `0.0.0.9000`, commit [`05c2a73`](https://github.com/f-slg/fhircore/tree/05c2a73b8d82678a2fbaabf9ca66baee63d4e351), en el [PR #1 en borrador](https://github.com/f-slg/fhircore/pull/1). La revisión inicial de `main` conserva únicamente las primitivas seleccionadas de R4. No se trata de un servidor FHIR, un validador clínico certificado, un constructor general ni un identificador maestro de pacientes.

## Lugar dentro de la familia FHIR Stack for R

| Paquete | Responsabilidad prevista |
|---|---|
| **fhircore** | Contratos de versión, catálogos, metadatos de elementos, comparación estructural, claves de identidad y trazabilidad. |
| [fhirbuild](https://github.com/f-slg/fhirbuild) | Construcción explícita de recursos, grafos y adaptadores de transformación. |
| [fhirviews](https://github.com/f-slg/fhirviews) | Cliente FHIR, analítica y ViewDefinitions. |
| [fhiretl](https://github.com/f-slg/fhiretl) | Extracción, transformación, planificación de publicación y recuperación. |
| [fhirstack](https://github.com/f-slg/fhirstack) | Instalación conjunta, compatibilidad e integración. |

El núcleo requiere R >= 4.1, `digest` y `jsonlite`, sin depender de los otros paquetes ni de un servidor sanitario. La adopción por parte de los compañeros se realiza progresivamente en ramas de desarrollo; no se presume integración automática entre todas las ramas principales.

## Instalación reproducible

```r
install.packages("remotes")
remotes::install_github(
  "f-slg/fhircore",
  ref = "05c2a73b8d82678a2fbaabf9ca66baee63d4e351",
  upgrade = "never"
)
library(fhircore)
core_versions()
core_model_capabilities()
core_capabilities()
```

La instalación del paquete R no descarga modelos HL7. Para la revisión inicial de primitivas R4, usa el pin `566d1e37f53fc86b8ea52c3c55ab63e4edc7099d`; los nuevos ejemplos requieren el candidato indicado arriba.

## Inventarios y evidencia

| FHIR | Versión exacta | Recursos concretos | Filas de metadatos |
|---|---|---:|---:|
| DSTU1 | `0.0.82` | 49 nombres históricos, no importados | — |
| DSTU2 | `1.0.2` | 94 | 3.536 |
| STU3 | `3.0.2` | 117 | 5.260 |
| R4 | `4.0.1` | 146 | 7.138 |
| R4B | `4.3.0` | 141 | 7.246 |
| R5 | `5.0.0` | 158 | 8.896 |
| R6 experimental | `6.0.0-snapshot1` | 120 | 7.113 |
| **Total moderno por versión** | | **776** | **39.189** |

Estas cifras son definiciones leídas por edición, no 776 nombres distintos ni 39.189 casos clínicos. R4 contiene 143 candidatos orientados a filas y tres recursos especiales (Binary, Bundle, Parameters). DSTU1 conserva un índice histórico; R6 está fijado a una edición experimental concreta. El índice público de R6 enumera 120 tipos, aunque su texto indica 119; la lista coincide con el paquete observado.

El candidato exacto superó [6/6 trabajos de inventario oficial](https://github.com/f-slg/fhircore/actions/runs/51974683469), [2/2 de comparación estructural](https://github.com/f-slg/fhircore/actions/runs/51974683725) y [3/3 R CMD check](https://github.com/f-slg/fhircore/actions/runs/51974683474). Estas pruebas no acreditan conformidad clínica, validación por perfiles, equivalencia entre versiones ni compatibilidad de construcción en todos los recursos.

## Modelos locales y verificación

```r
r4_names <- core_observed_model_catalog("4.0.1")
table(r4_names$category)
core_dstu1_catalog()
```

Para inspeccionar campos, primero adquiere el archivo oficial exacto de forma autorizada, verifica su huella de archivo y procedencia, extráelo de forma segura y fija un manifiesto SHA-256 aprobado. El núcleo solo recibe el directorio plano `package/`; no descarga ni descomprime archivos.

Este ejemplo repite el inventario registrado por CI. Define `FHIRCORE_R4_PACKAGE` con la ruta a tu directorio local, **ya verificado y aprobado**; las huellas observadas permiten reproducir, no autenticar independientemente al editor.

```r
locks <- read.csv(
  system.file("extdata", "model-observed-packages.csv",
              package = "fhircore", mustWork = TRUE),
  stringsAsFactors = FALSE
)
pin <- locks[locks$version == "4.0.1", "manifest_fingerprint"]
directory <- Sys.getenv("FHIRCORE_R4_PACKAGE")
stopifnot(dir.exists(directory))
stopifnot(identical(core_model_manifest(directory)$fingerprint, pin))

inventory <- core_import_models(directory, "4.0.1", pin)
inventory$counts
core_assert_model_inventory(inventory,
                            r4_names$resource_type[!r4_names$abstract])

model <- core_model_open(directory, "4.0.1", pin, max_cached = 2L)
observation <- core_model_elements(model, "Observation")
observation$elements[observation$elements$path == "Observation.value[x]",
                     c("path", "min", "max", "choice", "type_codes")]
core_model_cache_info(model)
```

Los metadatos preservan rutas originales, cardinalidades, elecciones, segmentos repetidos, tipos y perfiles de referencia sin deduplicar ni inferir equivalencias. `core_model_diff()`, con dos modelos locales verificados, devuelve cambios, adiciones, ausencias y ambigüedades; no genera conversiones ni pruebas de pérdida real. El [README completo](README.md#compare-exact-releases) muestra el ejemplo R4–R5.

## Identidad, referencias y trazabilidad

```r
p <- list(resourceType = "Patient", id = "123",
          meta = list(versionId = "1"))
ledger <- core_scoped_identity_ledger(
  list(p, p, p), c("siteA", "siteA", "siteB")
)
ledger[, c("logical_key", "version_key",
           "repeated_known_resource_version",
           "cross_source_local_ambiguity")]

core_scoped_reference("Patient/123/_history/1", "siteA")
core_wire_fingerprint('{"value":0.50}') !=
  core_wire_fingerprint('{"value":0.5}')

report <- core_loss_report("Patient.id", "copied", "preserved")
core_assert_no_reported_loss(report)
```

La clave conserva origen, versión FHIR, tipo/id e historial cuando existe, sin comparar identificadores de negocio ni fusionar personas. El historial desconocido queda como `NA`; las referencias absolutas o lógicas no se resuelven ni reciben claves ficticias. Las primitivas originales de referencia se limitan a R4; el registro de identidad léxico admite los catálogos modernos. El registro de contratos de transformación solo contiene metadatos, no ejecuta mapeos.

## Seguridad y límites

Los modelos locales se leen con límites de archivo y cantidad, selección plana, comprobaciones de enlaces simbólicos y huellas exactas; se distingue la representación de análisis JSON de los bytes originales (incluido un posible BOM UTF-8 histórico). La caché local está acotada y cada definición vuelve a comprobarse por huella. Estas protecciones no sustituyen aislamiento del entorno ni autenticación independiente de los artefactos.

Los hashes y las claves no anonimizan datos. No uses pacientes reales en pruebas públicas, ejemplos ni informes de errores. No se redistribuyen los paquetes completos de modelos HL7; utiliza las fuentes oficiales conforme a sus términos. La [documentación extensa en inglés](README.md#security-and-reproducibility) incluye reproducción, límites concretos y enlaces de CI.

Licencia del software: [MIT](LICENSE.md). Consulta [CITATION.cff](CITATION.cff), [CONTRIBUTING.md](CONTRIBUTING.md) y [ROADMAP.md](ROADMAP.md).

En esta rama se prepara una posible primera versión `0.1.0`; las referencias a `0.0.0.9000` corresponden al candidato previamente verificado. No se ha enviado nada a CRAN. Consulta [preflight](cran-comments.md). HL7 y FHIR son marcas registradas de Health Level Seven International; su mención no constituye respaldo institucional.

## Candidato integrado propuesto 0.1.0 (no publicado)

La [rama de integración](https://github.com/f-slg/fhircore/tree/qa/integrated-core-release) reúne el preflight exacto [a93e042](https://github.com/f-slg/fhircore/tree/a93e04227ff6086804ff158f37e9ba713858b098) y el [candidato de metadatos de tipos de datos de las seis versiones](https://github.com/f-slg/fhircore/tree/970ca940f6e3b1ba58de8722de98bbb8967b83da). El [commit integrado exacto af19c2e](https://github.com/f-slg/fhircore/tree/af19c2e66c9910ada47d05b273dc464cea5b518f) superó la [prevalidación sin red](https://github.com/f-slg/fhircore/actions/runs/51994831272) en R 4.1.3 y R-devel: 480 aserciones sintéticas instaladas por entorno, 0 errores, 0 advertencias y una nota de verificación del reloj. Se deshabilitó explícitamente la verificación remota de CRAN; la regresión independiente del modelo R4 exacto pasó. Los ejemplos anteriores de instalación corresponden a revisiones históricas. No implica compatibilidad automática con los demás paquetes ni envío a CRAN.

La [auditoría exacta](https://github.com/f-slg/fhircore/actions/runs/51990499620) observó 351 definiciones base por edición y 2.963 filas: DSTU2 33/271, STU3 53/437, R4 61/523, R4B 63/525, R5 69/584 y R6 snapshot1 experimental 72/623. Incluye tipos primitivos/complejos y abstractos. DSTU2 conserva clasificación histórica explícita, no equivalencias inferidas. DSTU1 continúa siendo solo índice histórico. Con un modelo local fijado por manifiesto, `core_model_datatypes(h)` y `core_model_datatype_elements(h, "HumanName")` inspeccionan los metadatos base; no evalúan valores, invariantes, perfiles clínicos ni terminología. No se distribuyen archivos completos de modelos HL7.
