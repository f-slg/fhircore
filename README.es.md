# fhircore

**Núcleo versionado de metadatos, identidad y trazabilidad para interoperabilidad sanitaria en R.**

[Documentación completa (English)](README.md) · [Arquitectura](docs/adr/0001-shared-core.md) · [Inventario de modelos](https://github.com/f-slg/fhircore/blob/af19c2e66c9910ada47d05b273dc464cea5b518f/docs/MODEL-INVENTORY.md) · [Verificación institucional](https://github.com/f-slg/fhircore/blob/af19c2e66c9910ada47d05b273dc464cea5b518f/docs/INSTITUTIONAL-QA.md) · [Seguridad](SECURITY.md)

> **Estado: candidato estable propuesto `0.1.0`, congelado y verificado, no publicado.** El código exacto revisado es [`af19c2e`](https://github.com/f-slg/fhircore/tree/af19c2e66c9910ada47d05b273dc464cea5b518f). La rama principal `main` conserva la implementación inicial `0.0.0.9000` de primitivas R4 [`566d1e3`](https://github.com/f-slg/fhircore/tree/566d1e37f53fc86b8ea52c3c55ab63e4edc7099d); este README documenta el candidato fijado por commit, no funciones incorporadas ya a main. No es un servidor FHIR, un validador certificado, un constructor general ni un índice maestro de pacientes.

## Congelamiento y compatibilidad de la versión propuesta

El [informe exacto del congelamiento](https://github.com/f-slg/fhircore/blob/15a62bd873aeeb05802432095187d4ba5b30c99a/docs/FINAL-FIVE-SOURCE-FREEZE.md) y el [manifiesto inmutable de commits, tamaños y SHA-256](https://github.com/f-slg/fhircore/blob/15a62bd873aeeb05802432095187d4ba5b30c99a/docs/FINAL-FIVE-SOURCE-FREEZE.csv) documentan la compilación ordinaria e instalación de las cinco fuentes, y las pruebas sintéticas locales de compatibilidad R4/R5, en un entorno sin acceso a la red ([CI 52006642444](https://github.com/f-slg/fhircore/actions/runs/52006642444)).

Las versiones propuestas probadas conjuntamente son fhirviews 0.6.0, fhircore 0.1.0, fhirbuild 0.2.0, fhiretl 0.2.0 y fhirstack 0.1.0, exactamente en los commits del manifiesto. La fuente congelada de fhircore pesa 38.902 bytes, contiene 40 miembros y tiene SHA-256 `a3f638b4817c7412055a6c7b4552639491fc1fa7fb77de21fe1d27bb2a6d5c5d`. Una nueva compilación puede generar bytes diferentes por marcas temporales del archivo.

El [artefacto temporal de las cinco fuentes](https://github.com/f-slg/fhircore/actions/runs/52006642444/artifacts/17935057207) vence el **9 de enero de 2027 a las 16:03:22 de Ecuador** (21:03:22 UTC); no es un lanzamiento, etiqueta o envío a CRAN. El manifiesto queda disponible después del vencimiento. No se presume compatibilidad automática entre todas las ramas principales, todos los campos o todas las versiones FHIR.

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
  ref = "af19c2e66c9910ada47d05b273dc464cea5b518f",
  upgrade = "never"
)
library(fhircore)
core_versions()
core_model_capabilities()
core_capabilities()
```

La instalación del paquete R puede obtener dependencias de R, pero no descarga modelos HL7 ni contacta servidores sanitarios. Verifica que `packageVersion("fhircore")` sea `0.1.0`; instalar sin `ref` actualmente instala la fuente inicial. Para la revisión inicial de primitivas R4, usa el pin `566d1e37f53fc86b8ea52c3c55ab63e4edc7099d`; los nuevos ejemplos requieren el candidato indicado arriba.

## Inventarios y evidencia

| FHIR | Versión exacta | Recursos concretos | Bases abstractas | Filas de elementos concretos | Definiciones base de tipos de datos | Filas de tipos de datos |
|---|---|---:|---:|---:|---:|---:|
| DSTU1 | `0.0.82` | 49 nombres históricos, no importados | — | — | — | — |
| DSTU2 | `1.0.2` | 94 | 2 | 3.536 | 33 | 271 |
| STU3 | `3.0.2` | 117 | 2 | 5.260 | 53 | 437 |
| R4 | `4.0.1` | 146 | 2 | 7.138 | 61 | 523 |
| R4B | `4.3.0` | 141 | 2 | 7.246 | 63 | 525 |
| R5 | `5.0.0` | 158 | 4 | 8.896 | 69 | 584 |
| R6 experimental | `6.0.0-snapshot1` | 120 | 4 | 7.113 | 72 | 623 |
| **Total moderno por edición** | | **776** | **16** | **39.189** | **351** | **2.963** |

Estas cifras son definiciones leídas por edición, no 776 nombres distintos, 351 tipos de datos únicos ni 39.189 casos clínicos. Las definiciones de tipos de datos incluyen primitivas, complejas y abstractas; DSTU2 conserva las bases históricas identificables, no los alias restringidos. R4 contiene 143 candidatos orientados a filas y tres recursos especiales (Binary, Bundle, Parameters). DSTU1 conserva un índice histórico; R6 está fijado a una edición experimental concreta. El índice público de R6 enumera 120 tipos, aunque su texto indica 119; la lista coincide con el paquete observado.

### Alcance de las capacidades

| Capacidad | Alcance en el candidato |
|---|---|
| Catálogo de modelos | Índice histórico DSTU1; inventarios observados de seis ediciones modernas. |
| Elementos de recursos, tipos de datos y comparación estructural | Directorios locales con manifiesto exacto; R6 snapshot1 experimental. |
| Primitivas originales de identidad y referencia | Subconjunto léxico de R4; no validación de instancias. |
| Registro de identidad por origen | Seis catálogos modernos; mantiene el historial y la ambigüedad; no fusiona pacientes. |
| Referencias con claves de origen | R4; clasifica candidatos, no resuelve referencias. |
| Construcción, validación clínica/de perfiles, términos, vistas SQL-on-FHIR y conversiones | No implementadas por fhircore. |

### Evidencia reproducible (26 de diciembre de 2026)

- [6/6 trabajos de inventario oficial](https://github.com/f-slg/fhircore/actions/runs/51974683469) y [auditoría integral](https://github.com/f-slg/fhircore/actions/runs/51982562000): 776 concretos, 16 abstractos, 39.395 filas incluidas las bases abstractas y 572 comparaciones entre modelos de ediciones adyacentes.
- [Tipos de datos seis ediciones](https://github.com/f-slg/fhircore/actions/runs/51990499620): 351 definiciones y 2.963 filas; no validación de valores ni perfiles.
- [Estrés multisistema](https://github.com/f-slg/fhircore/actions/runs/51987587355): 100.000 filas sintéticas, diez establecimientos, 20.000 claves de origen/edición, 60.000 versiones conocidas distintas, 40.000 filas con versión conocida repetida y 20.000 sin historial conocido; ninguna afirmación de equivalencia de pacientes.
- [R CMD check candidato de desarrollo](https://github.com/f-slg/fhircore/actions/runs/51974683474): tres sistemas; [candidato exacto 0.1.0 en Windows y macOS](https://github.com/f-slg/fhircore/actions/runs/51998902392): R 4.6.2, cero errores/advertencias/notas por trabajo, `--as-cran --no-manual` sin comprobaciones remotas de incoming.
- [Manual de referencia exacto 0.1.0](https://github.com/f-slg/fhircore/actions/runs/52002107650): 12 páginas y 106.415 bytes; índice y texto de API verificados. PDF separado, no incluido en paquete fuente; no equivale a un R CMD check completo con manual.
- [Congelamiento exacto de cinco fuentes](https://github.com/f-slg/fhircore/actions/runs/52006642444): compilación e instalación ordinarias y smoke sintético local R4/R5, sin escrituras remotas.

El candidato contiene [nombres de recursos observados](https://github.com/f-slg/fhircore/blob/af19c2e66c9910ada47d05b273dc464cea5b518f/inst/extdata/model-observed.csv), [huellas de archivos oficiales y manifiestos](https://github.com/f-slg/fhircore/blob/af19c2e66c9910ada47d05b273dc464cea5b518f/inst/extdata/model-observed-packages.csv) y [pruebas](https://github.com/f-slg/fhircore/tree/af19c2e66c9910ada47d05b273dc464cea5b518f/tests/testthat). Son huellas reproducibles de bytes, no firmas independientes del editor.

### Validador oficial independiente: evidencia y límites

En ramas QA separadas se ejecutó el **HL7 FHIR Validator CLI 7.0.11**, con JAR y paquete local R4 fijados, sin servidor de terminología y con aislamiento de red verificado. No está incorporado ni es ejecutado por fhircore.

- [Inventario de 146 diagnósticos](https://github.com/f-slg/fhircore/blob/d05d96dac2b83f350d8f138b1a23ec57ac0c0cb1/docs/OFFICIAL-VALIDATOR-R4-ALL-146.md): un OperationOutcome por cada tipo concreto de R4 con la muestra fijada; **59 sin errores/fatales, 87 con errores**, 485 errores y 526 advertencias en total. Se conservan los errores; no se afirma validación completa de los recursos.
- [Grafo sintético cerrado de vigilancia](https://github.com/f-slg/fhircore/blob/91a0542995a73aee53b9041e7f0f817c70019352/docs/OFFICIAL-VALIDATOR-SURVEILLANCE-GRAPH.md): ocho recursos de cinco tipos; evaluación individual con ocho errores por referencias no resueltas, colección cerrada con los mismos recursos **0 errores y 12 advertencias**. Los controles negativos por código obligatorio ausente y referencia inexistente detectaron errores. No se ejecutó ninguna transacción.

Estos resultados no acreditan conformidad clínica, nacional o institucional, certificación, equivalencia semántica, terminología completa ni preparación productiva.

## Modelos locales y verificación

```r
r4_names <- core_observed_model_catalog("4.0.1")
table(r4_names$category)
core_dstu1_catalog()
```

Para inspeccionar campos, primero adquiere el archivo oficial exacto de forma autorizada, verifica su huella de archivo y procedencia, extráelo de forma segura y fija un manifiesto SHA-256 aprobado. El núcleo solo recibe el directorio plano `package/`; no descarga ni descomprime archivos.

Este ejemplo repite el inventario registrado por CI. Define `FHIRCORE_R4_ARCHIVE` con el archivo revisado y `FHIRCORE_R4_PACKAGE` con la ruta a tu directorio local, **ya verificado y aprobado**; las huellas observadas permiten reproducir, no autenticar independientemente al editor.

```r
locks <- read.csv(
  system.file("extdata", "model-observed-packages.csv",
              package = "fhircore", mustWork = TRUE),
  stringsAsFactors = FALSE
)
r4_lock <- locks[locks$version == "4.0.1", , drop = FALSE]
pin <- r4_lock$manifest_fingerprint
archive <- Sys.getenv("FHIRCORE_R4_ARCHIVE")
directory <- Sys.getenv("FHIRCORE_R4_PACKAGE")
stopifnot(file.exists(archive), dir.exists(directory))
stopifnot(identical(digest::digest(file = archive, algo = "sha256"),
                    r4_lock$archive_sha256))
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

### Tipos de datos base

```r
subset(core_model_datatypes(model),
       datatype %in% c("Identifier", "HumanName", "Quantity"))
human_name <- core_model_datatype_elements(model, "HumanName")
head(human_name$elements[, c("path", "min", "max", "type_codes")])
human_name[c("version", "kind", "source_kind", "classification",
             "fingerprint", "manifest_fingerprint", "validation")]
```

El lector y la caché son compartidos por los recursos y tipos de datos. DSTU2 conserva `source_kind=datatype`, clasifica bases mediante nombres históricos explícitos y preserva los elementos sin código de tipo. No convierte alias restringidos en bases. Los tipos desconocidos, perfiles restringidos y recursos solicitados como tipos de datos se rechazan; las bases abstractas requieren habilitación expresa.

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

La clave conserva origen, versión FHIR, tipo/id e historial cuando existe, sin comparar identificadores de negocio ni fusionar personas. El historial desconocido queda como `NA`; los conflictos por identidad local entre fuentes o ediciones quedan señalados; las referencias absolutas o lógicas no se resuelven ni reciben claves ficticias. Las primitivas originales de referencia se limitan a R4; el registro de identidad léxico admite los catálogos modernos. El registro de contratos de transformación solo contiene metadatos, no ejecuta mapeos. Por ejemplo:

```r
core_identity(p)$local_key
core_reference("Observation/demo/_history/1")
core_reference_type("Patient/123", "Patient")
core_provenance('{"value":0.50}', "mapping-v1")
core_standard_registry()
contract <- core_transform_contract("hl7v2", "2.5.1", "ER7", "4.0.1",
                                    "revisión sintética de mapeo")
stopifnot(!contract$executable)
```

Los contratos describen ediciones HL7 v2 ER7, CDA R2.0, interacciones V3 NE2008 y FHIR; no ofrecen conversión. Los estados cerrados del reporte de pérdidas son `preserved`, `normalized`, `unmapped`, `lost`. La puerta estricta rechaza incluso normalización reportada; ausencia de pérdida declarada no demuestra equivalencia.

## Seguridad y límites

Los modelos locales se leen con límites de archivo y cantidad, selección plana, comprobaciones de enlaces simbólicos y huellas exactas; se distingue la representación de análisis JSON de los bytes originales (incluido un posible BOM UTF-8 histórico). La caché local está acotada y cada definición vuelve a comprobarse por huella. Estas protecciones no sustituyen aislamiento del entorno ni autenticación independiente de los artefactos.

Los hashes y las claves no anonimizan datos. No uses pacientes reales en pruebas públicas, ejemplos ni informes de errores. No se redistribuyen los paquetes completos de modelos HL7; utiliza las fuentes oficiales conforme a sus términos. La [documentación extensa en inglés](README.md#security-and-reproducibility) incluye reproducción, límites concretos y enlaces de CI.

## Reproducción y contribuciones

El modelo se lee de una carpeta plana `package/`, no URL ni lector de archivo comprimido, con 2–5.000 archivos seleccionados, hasta 16 MiB cada uno y 512 MiB agregados, sin enlaces simbólicos en archivos seleccionados. La caché admite 0–32 definiciones y verifica sus huellas incluso en acceso repetido. Estas protecciones no sustituyen aislamiento, autenticación del editor ni políticas de acceso.

Con las dependencias instaladas y un checkout aislado en el commit candidato, reproduce la compilación con `R CMD build .` y la comprobación `R CMD check --no-manual fhircore_0.1.0.tar.gz`. El [README en inglés](README.md#security-and-reproducibility) contiene enlaces a la verificación de inventarios, comparación y pruebas institucionales.

Consulta [CITATION.cff](CITATION.cff), [CONTRIBUTING.md](CONTRIBUTING.md), [ROADMAP.md](ROADMAP.md) y [SECURITY.md](SECURITY.md). La decisión de arquitectura conserva la idea de un núcleo Rust/ER7 compartido futuro, sin afirmar un conversor HL7v2 implementado en este paquete. Reporta casos reproducibles con datos sintéticos y versiones/huellas exactas.

**Licencia y nomenclatura.** [MIT](LICENSE.md) para el código y documentación originales; los nombres y metadatos de versiones provenientes de la especificación CC0 se atribuyen a Health Level Seven International. Otros artefactos/modelos HL7 quedan sujetos a sus términos aplicables. HL7 y FHIR son marcas registradas de Health Level Seven International; la mención no constituye respaldo, certificación ni afiliación. La autorización escrita para la propuesta de nombre/marca y la revisión de publicación del mantenedor siguen pendientes ([preflight](https://github.com/f-slg/fhircore/blob/af19c2e66c9910ada47d05b273dc464cea5b518f/cran-comments.md)). No se ha publicado ni etiquetado el candidato 0.1.0, no se ha enviado a CRAN ni se afirma aceptación. Este paquete R es independiente y no tiene relación con el proyecto Android OpenSRP FHIR Core.
