# fhircore <img src="man/figures/logo.png" align="right" height="120" alt="Logotipo hexagonal de fhircore" />

**Piezas básicas para trabajar con datos HL7® FHIR® en R: comprobar la versión, identificar recursos, clasificar referencias, sacar la huella de los datos originales y anotar lo que cambia al transformarlos.**

[English](README.md) · [Seguridad](SECURITY.md) · [Novedades](NEWS.md) · [Hoja de ruta](ROADMAP.md) · [Arquitectura](docs/adr/0001-shared-core.md) · [Evidencia técnica](docs/EVIDENCIA.md)

[![Licencia MIT](https://img.shields.io/badge/licencia-MIT-blue.svg)](LICENSE.md)
[![R](https://img.shields.io/badge/R-%E2%89%A5%204.1-276DC3.svg)](DESCRIPTION)
[![R-CMD-check](https://github.com/f-slg/fhircore/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/f-slg/fhircore/actions/workflows/R-CMD-check.yaml)

> **Estado: versión de desarrollo 0.0.0.9000. No está en CRAN.** Úsala solo con
> datos ficticios. No es un servidor FHIR, ni un validador certificado, ni un
> índice de pacientes, ni un conversor. Existe aparte un candidato 0.1.0 con más
> funciones: está descrito en la [evidencia técnica](docs/EVIDENCIA.md) y **no**
> es lo que instalas al seguir este README.

## Índice

- [Qué problema resuelve](#qué-problema-resuelve)
- [Conceptos mínimos](#conceptos-mínimos)
- [Instalación](#instalación)
- [Primeros pasos](#primeros-pasos)
- [Recorrido completo](#recorrido-completo)
- [Referencia de funciones](#referencia-de-funciones)
- [Cómo encaja con los demás paquetes](#cómo-encaja-con-los-demás-paquetes)
- [Formatos de entrada y salida](#formatos-de-entrada-y-salida)
- [Errores frecuentes](#errores-frecuentes)
- [Preguntas frecuentes](#preguntas-frecuentes)
- [Seguridad, privacidad y límites](#seguridad-privacidad-y-límites)
- [Estado, versiones y evidencia](#estado-versiones-y-evidencia)
- [Desarrollo y pruebas](#desarrollo-y-pruebas)
- [Cómo citar](#cómo-citar)
- [Licencia y marcas](#licencia-y-marcas)

## Qué problema resuelve

Imagina que un laboratorio te envía un archivo con el peso de una persona. Lo
lees en R, lo pasas a una tabla y la guardas. Un mes después alguien pregunta:

- ¿La tabla salió de este archivo o de otro casi igual?
- ¿El archivo decía `72.50` o `72.5`? Parece lo mismo, pero el primero indica una
  medición con dos decimales.
- ¿Qué datos del archivo no llegaron a la tabla?
- ¿A qué paciente apuntaba la medición, y en qué servidor?

`fhircore` te da funciones pequeñas para dejar constancia de esas respuestas
mientras trabajas. No transforma los datos por ti: te ayuda a registrar qué
entró, qué era y qué cambió.

**Úsalo cuando:**

- escribes un script o un paquete que lee recursos FHIR R4 y quieres que falle
  pronto si le llega otra versión;
- necesitas la huella SHA-256 de los bytes que recibiste;
- quieres saber de qué clase es una referencia antes de intentar seguirla;
- quieres una lista ordenada de los campos que se perdieron o cambiaron.

**No lo uses para:**

- validar que un recurso cumple FHIR o un perfil nacional;
- buscar, leer o guardar datos en un servidor;
- decidir si dos registros son de la misma persona;
- convertir entre versiones de FHIR o desde HL7 v2;
- anonimizar datos.

## Conceptos mínimos

| Término | Qué significa aquí |
|---|---|
| **FHIR** | Estándar de HL7 para intercambiar datos de salud. Se escribe casi siempre en JSON. |
| **R4** | La versión 4.0.1 de FHIR. Es la única que aceptan las funciones de este paquete. R4B, R5 y R6 aparecen en la lista de versiones, solo como información. |
| **Recurso** | Una ficha FHIR: un paciente (`Patient`), una medición (`Observation`), una atención (`Encounter`). |
| **`resourceType` e `id`** | El tipo y el identificador de la ficha dentro de un servidor. Juntos forman una clave como `Patient/demo-p1`. |
| **Referencia** | Un enlace de una ficha a otra. Por ejemplo, la medición apunta a `Patient/demo-p1`. |
| **Recurso contenido** | Una ficha guardada dentro de otra. Se enlaza con `#` y su id: `#med1`. |
| **Huella (SHA-256)** | Un código de 64 caracteres calculado a partir de los bytes. Si cambia un solo byte, cambia la huella. |
| **Procedencia** | El registro de qué entrada y qué reglas se usaron. |
| **Capacidad** | Una operación con nombre, como `identity` o `reference`, que una versión de FHIR puede tener disponible o no. |

## Instalación

### Qué necesitas

| Requisito | Detalle |
|---|---|
| R | 4.1.0 o posterior |
| Paquetes de R | `digest`, que se instala solo |
| Sistema | Linux, Windows o macOS. `fhircore` está escrito solo en R y no se compila. |
| Red | Solo para instalar. Ninguna función del paquete se conecta a internet. |

En Linux, `digest` puede instalarse desde su código fuente. En ese caso
necesitas un compilador (en Debian y Ubuntu, el paquete `r-base-dev`). En
Windows y macOS, CRAN suele ofrecer `digest` ya compilado.

### Instalar desde GitHub

```r
install.packages("remotes")
remotes::install_github("f-slg/fhircore", upgrade = "never")
```

Varios commits comparten el número 0.0.0.9000. Si quieres repetir un trabajo más
adelante, anota el commit y úsalo al instalar:

```r
remotes::install_github("f-slg/fhircore", ref = "<sha-del-commit>", upgrade = "never")
```

Los ejemplos del recorrido leen JSON con `jsonlite`. No es una dependencia de
`fhircore`; instálalo aparte si no lo tienes:

```r
install.packages("jsonlite")
```

### Comprobar la instalación

```r
library(fhircore)
packageVersion("fhircore")
core_wire_fingerprint("abc")
```

```text
[1] ‘0.0.0.9000’
[1] "sha256:ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
```

La huella de `"abc"` es un valor de prueba conocido de SHA-256. Si ves
`sha256:ba7816bf...`, todo funciona. Para la ayuda, escribe `?core_reference`:
las nueve funciones comparten una sola página, en inglés.

## Primeros pasos

Copia y pega este bloque. Todos los datos son inventados.

```r
library(fhircore)

paciente <- list(resourceType = "Patient", id = "demo-p1")

core_identity(paciente)$local_key
core_reference("Patient/demo-p1")$kind
core_wire_fingerprint('{"value":0.50}') == core_wire_fingerprint('{"value":0.5}')
```

```text
[1] "Patient/demo-p1"
[1] "relative"
[1] FALSE
```

Qué ves:

1. `Patient/demo-p1` es la clave de la ficha **dentro de su servidor**.
2. `relative` indica que la referencia tiene la forma `Tipo/id`, sin dirección de
   servidor.
3. `FALSE` indica que `0.50` y `0.5` no son los mismos bytes, aunque el número
   valga igual.

## Recorrido completo

Vas a recibir una medición de peso ficticia, pasarla a una tabla de una fila y
dejar constancia de lo que ocurrió.

### Paso 1. Comprueba la versión antes de empezar

```r
core_require_version("4.0.1", "identity")
core_require_version("4.0.1", "reference")
```

No sale nada: es lo correcto. La función solo habla cuando algo falla. Si pides
una versión que el paquete no admite, el script se detiene:

```r
core_require_version("5.0.0", "identity")
```

```text
Error: fhircore_capability_unavailable_for_version
```

### Paso 2. Guarda la huella de lo que recibiste

Aquí se simula el archivo del laboratorio. La huella se calcula sobre los bytes
del archivo, antes de interpretarlo.

```r
archivo <- tempfile(fileext = ".json")
texto <- paste0(
  '{"resourceType":"Observation","id":"demo-o1","status":"final",',
  '"subject":{"reference":"Patient/demo-p1"},',
  '"valueQuantity":{"value":72.50,"unit":"kg"}}'
)
writeBin(charToRaw(texto), archivo)

bytes <- readBin(archivo, what = "raw", n = file.size(archivo))
huella <- core_wire_fingerprint(bytes)
huella
```

```text
[1] "sha256:03b1211be93305d1bf6d6de5e5edb541a8eb8bd9c7cfe689027d6db3f3d13787"
```

Hazlo en este orden. Si lees el JSON y lo vuelves a escribir, ya no tienes los
mismos bytes:

```r
recurso <- jsonlite::fromJSON(rawToChar(bytes), simplifyVector = FALSE)
reescrito <- as.character(jsonlite::toJSON(recurso, auto_unbox = TRUE))
reescrito
core_wire_fingerprint(reescrito) == huella
```

```text
[1] "{\"resourceType\":\"Observation\",\"id\":\"demo-o1\",\"status\":\"final\",\"subject\":{\"reference\":\"Patient/demo-p1\"},\"valueQuantity\":{\"value\":72.5,\"unit\":\"kg\"}}"
[1] FALSE
```

Fíjate en que `72.50` se convirtió en `72.5` al pasar por R.

### Paso 3. Identifica la ficha

```r
identidad <- core_identity(recurso)
str(identidad)
```

```text
List of 4
 $ version      : chr "4.0.1"
 $ resource_type: chr "Observation"
 $ id           : chr "demo-o1"
 $ local_key    : chr "Observation/demo-o1"
```

`local_key` sirve para distinguir fichas de un mismo servidor. Otro hospital
puede tener también un `Observation/demo-o1` que no tenga nada que ver.

### Paso 4. Mira a quién apunta

```r
enlace <- core_reference(recurso$subject)
str(enlace)
```

```text
List of 4
 $ kind         : chr "relative"
 $ resource_type: chr "Patient"
 $ id           : chr "demo-p1"
 $ version_id   : NULL
```

La función clasifica el enlace. No comprueba que ese paciente exista.

Con varias referencias, puedes hacer una tabla:

```r
enlaces <- c("Patient/demo-p1", "Patient/demo-p1/_history/2", "#med1",
             "https://ejemplo.invalid/fhir/Patient/9")
clase <- vapply(enlaces, function(x) core_reference(x)$kind, character(1))
data.frame(enlace = enlaces, clase = unname(clase))
```

```text
                                  enlace              clase
1                        Patient/demo-p1           relative
2             Patient/demo-p1/_history/2 relative_versioned
3                                  #med1          contained
4 https://ejemplo.invalid/fhir/Patient/9      absolute_http
```

### Paso 5. Haz tu transformación

Esta parte es tuya. `fhircore` no la hace ni la supervisa.

```r
fila <- data.frame(
  medicion = identidad$local_key,
  paciente = paste(enlace$resource_type, enlace$id, sep = "/"),
  peso     = recurso$valueQuantity$value
)
fila
```

```text
             medicion        paciente peso
1 Observation/demo-o1 Patient/demo-p1 72.5
```

### Paso 6. Anota qué se conservó y qué no

Declara, campo por campo, lo que pasó. En la tabla no hay columna para el
estado ni para la unidad, y el peso perdió un cero final.

```r
informe <- core_loss_report(
  path = c("Observation.id", "Observation.subject.reference",
           "Observation.valueQuantity.value", "Observation.valueQuantity.unit",
           "Observation.status"),
  code = c("copied", "copied", "decimal_scale_changed", "no_column", "no_column"),
  status = c("preserved", "preserved", "normalized", "unmapped", "unmapped")
)
informe
```

```text
                             path                  code     status
1                  Observation.id                copied  preserved
2   Observation.subject.reference                copied  preserved
3 Observation.valueQuantity.value decimal_scale_changed normalized
4  Observation.valueQuantity.unit             no_column   unmapped
5              Observation.status             no_column   unmapped
```

### Paso 7. Decide si puedes seguir

`core_assert_no_reported_loss()` es una barrera estricta. Detiene el proceso si
algún campo no está como `preserved`, incluso si solo cambió de formato.

```r
core_assert_no_reported_loss(informe)
```

```text
Error: fhircore_non_preserved_fields_reported
```

Mira qué filas lo causan:

```r
informe[informe$status != "preserved", ]
```

```text
                             path                  code     status
3 Observation.valueQuantity.value decimal_scale_changed normalized
4  Observation.valueQuantity.unit             no_column   unmapped
5              Observation.status             no_column   unmapped
```

Tú decides: añades columnas para la unidad y el estado, guardas el peso como
texto, o aceptas la pérdida y la dejas escrita. Este paquete no toma esa decisión.

### Paso 8. Guarda la procedencia

`mapping` es un texto (o unos bytes) que describe tus reglas. Lo más útil es
usar el contenido del script que hizo la transformación.

```r
procedencia <- core_provenance(bytes, mapping = "peso-a-tabla v1")
str(procedencia)
procedencia$input_fingerprint == huella

registro <- list(procedencia = procedencia, informe = informe)
destino <- tempfile(fileext = ".rds")
saveRDS(registro, destino)
identical(readRDS(destino), registro)
```

```text
List of 4
 $ contract           : chr "fhircore/provenance/1"
 $ fhir_version       : chr "4.0.1"
 $ input_fingerprint  : chr "sha256:03b1211be93305d1bf6d6de5e5edb541a8eb8bd9c7cfe689027d6db3f3d13787"
 $ mapping_fingerprint: chr "sha256:a698e84cc9b46f9a307003279e20707d5dc59b2b7effd211fc527debad647cf9"
[1] TRUE
[1] TRUE
```

Si mañana alguien duda del origen de la tabla, calcula otra vez la huella del
archivo y compárala con `input_fingerprint`.

## Referencia de funciones

El paquete exporta nueve funciones.

| Función | Para qué sirve | Qué devuelve |
|---|---|---|
| [`core_versions()`](#core_versions) | Ver las versiones de FHIR que el paquete conoce | `data.frame` de 4 filas |
| [`core_capabilities()`](#core_capabilities) | Ver qué operación está disponible en cada versión | `data.frame` de 32 filas |
| [`core_require_version()`](#core_require_version) | Detener el script si la versión no sirve | La versión, sin mostrarla |
| [`core_identity()`](#core_identity) | Obtener tipo, id y clave de un recurso | Lista |
| [`core_reference()`](#core_reference) | Clasificar una referencia | Lista |
| [`core_wire_fingerprint()`](#core_wire_fingerprint) | Calcular la huella SHA-256 | Texto |
| [`core_provenance()`](#core_provenance) | Unir versión, huella de la entrada y huella de las reglas | Lista |
| [`core_loss_report()`](#core_loss_report) | Declarar qué pasó con cada campo | `data.frame` |
| [`core_assert_no_reported_loss()`](#core_assert_no_reported_loss) | Detener el script si hay algo no conservado | `TRUE`, sin mostrarlo |

### `core_versions()`

No tiene argumentos. Lista las versiones que el paquete reconoce.

```r
core_versions()[, c("release", "version", "upstream_status", "implementation")]
```

```text
  release         version upstream_status             implementation
1      R4           4.0.1       published         partial_primitives
2     R4B           4.3.0       published                    planned
3      R5           5.0.0       published                    planned
4      R6 6.0.0-snapshot1        snapshot experimental_metadata_only
```

| Columna | Contenido |
|---|---|
| `release` | Nombre corto: `R4`, `R4B`, `R5`, `R6` |
| `version` | Número exacto. Es el valor que aceptan los argumentos `version` |
| `upstream_status` | Situación de la especificación: `published` o `snapshot` |
| `implementation` | Qué hace el paquete con ella. Solo R4 tiene algo hecho (`partial_primitives`) |
| `specification` | Dirección de la especificación |

### `core_capabilities()`

No tiene argumentos. Cruza las cuatro versiones con ocho operaciones. Para ver
solo lo que funciona:

```r
capacidades <- core_capabilities()
subset(capacidades, available)
unique(capacidades$capability[!capacidades$capability %in%
                                capacidades$capability[capacidades$available]])
```

```text
   version       capability available
1    4.0.1         identity      TRUE
5    4.0.1        reference      TRUE
9    4.0.1 wire_fingerprint      TRUE
13   4.0.1       provenance      TRUE
17   4.0.1      loss_report      TRUE
[1] "profile_validation" "conversion"         "hl7v2_parser"
```

La última línea muestra las operaciones que figuran en la lista pero **no están
hechas** en ninguna versión.

### `core_require_version()`

| Argumento | Acepta | Por defecto |
|---|---|---|
| `version` | Un texto con el número exacto: `"4.0.1"`. El nombre corto `"R4"` no vale | `"4.0.1"` |
| `capability` | Una operación de `core_capabilities()` | `"identity"` |

Devuelve la versión de forma invisible, o se detiene con un error.

```r
v <- core_require_version("4.0.1", "loss_report")
v
```

```text
[1] "4.0.1"
```

### `core_identity()`

| Argumento | Acepta | Por defecto |
|---|---|---|
| `resource` | Una lista con nombres, como la que da `jsonlite::fromJSON(x, simplifyVector = FALSE)`. Debe tener `resourceType` e `id` | Obligatorio |
| `version` | `"4.0.1"` | `"4.0.1"` |

Devuelve una lista con `version`, `resource_type`, `id` y `local_key`.

Reglas que comprueba:

- `resourceType` empieza por mayúscula y solo tiene letras sin tilde y números;
- `id` tiene entre 1 y 64 caracteres: letras sin tilde, números, punto y guion;
- todos los elementos de la lista tienen nombre y ninguno se repite.

No comprueba que el tipo exista en FHIR. Este ejemplo pasa, aunque `Banana` no
es un recurso:

```r
core_identity(list(resourceType = "Banana", id = "demo-1"))$local_key
```

```text
[1] "Banana/demo-1"
```

### `core_reference()`

| Argumento | Acepta | Por defecto |
|---|---|---|
| `reference` | Un texto, como `"Patient/demo-p1"`, o una lista con la forma de `Reference` de FHIR (`reference`, `type`, `identifier`, `display`) | Obligatorio |
| `version` | `"4.0.1"` | `"4.0.1"` |

Devuelve una lista con `kind`, `resource_type`, `id` y `version_id`. Los campos
que no se pueden saber quedan en `NULL`.

| `kind` | Ejemplo | Datos que rellena |
|---|---|---|
| `relative` | `Patient/demo-p1` | tipo e id |
| `relative_versioned` | `Patient/demo-p1/_history/2` | tipo, id y versión |
| `contained` | `#med1` | id |
| `container` | `#` | ninguno |
| `absolute_http` | `https://ejemplo.invalid/fhir/Patient/9` | ninguno |
| `urn_uuid` | `urn:uuid:00000000-0000-0000-0000-000000000001` | ninguno |
| `urn_oid` | `urn:oid:2.16.840.1` | ninguno |
| `logical_identifier` | lista con `identifier$value` y sin `reference` | ninguno |
| `display_only` | lista que solo tiene `display` | ninguno |

```r
str(core_reference("Patient/demo-p1/_history/2"))
core_reference(list(identifier = list(value = "FICTICIO-001")))$kind
core_reference(list(display = "Persona de ejemplo"))$kind
```

```text
List of 4
 $ kind         : chr "relative_versioned"
 $ resource_type: chr "Patient"
 $ id           : chr "demo-p1"
 $ version_id   : chr "2"
[1] "logical_identifier"
[1] "display_only"
```

Una dirección completa se deja sin dividir a propósito. El paquete no puede
saber si ese servidor es el tuyo, así que no te da un tipo ni un id:

```r
is.null(core_reference("https://ejemplo.invalid/fhir/Patient/9")$id)
```

```text
[1] TRUE
```

Si la lista incluye `type`, debe coincidir con el tipo de una referencia
relativa. Vale el nombre o su dirección oficial:

```r
core_reference(list(
  reference = "Patient/demo-p1",
  type = "http://hl7.org/fhir/StructureDefinition/Patient"
))$kind
```

```text
[1] "relative"
```

En las referencias absolutas y en las contenidas, `type` no se compara con el
destino.

### `core_wire_fingerprint()`

| Argumento | Acepta | Por defecto |
|---|---|---|
| `payload` | Bytes (`raw`) o un único texto. El texto se convierte a UTF-8 | Obligatorio |

Devuelve `sha256:` seguido de 64 caracteres. Usa bytes siempre que puedas: así
la huella no depende de cómo leíste el texto.

```r
core_wire_fingerprint(charToRaw("abc")) == core_wire_fingerprint("abc")
```

```text
[1] TRUE
```

Para un archivo, lee sus bytes con
`readBin(archivo, "raw", n = file.size(archivo))`. Si le pasas la ruta, obtienes
la huella del nombre, no la del contenido.

### `core_provenance()`

| Argumento | Acepta | Por defecto |
|---|---|---|
| `payload` | Bytes o texto de la entrada | Obligatorio |
| `mapping` | Bytes o texto que describe tus reglas | Obligatorio |
| `version` | `"4.0.1"` | `"4.0.1"` |

Devuelve una lista con `contract` (el nombre y número del formato de este
registro), `fhir_version`, `input_fingerprint` y `mapping_fingerprint`. No guarda
fecha, usuario ni los datos. Añádelos tú si los necesitas.

```r
names(core_provenance("entrada", "reglas v1"))
```

```text
[1] "contract"            "fhir_version"        "input_fingerprint"
[4] "mapping_fingerprint"
```

### `core_loss_report()`

| Argumento | Acepta | Por defecto |
|---|---|---|
| `path` | Rutas de campo, como `"Patient.name[0].family"` u `"Observation.value[x]"` | `character()` |
| `code` | Un motivo corto: empieza por minúscula y sigue con minúsculas, números o `_`; máximo 64 caracteres | `character()` |
| `status` | `"preserved"`, `"normalized"`, `"unmapped"` o `"lost"` | `character()` |

Los tres vectores deben tener el mismo largo: no se repiten valores. Devuelve un
`data.frame` con esas tres columnas.

El paquete solo fija los nombres de los estados. Una forma práctica de usarlos:

| `status` | Úsalo cuando |
|---|---|
| `preserved` | El valor llegó igual |
| `normalized` | Llegó, pero cambió de forma: `72.50` pasó a `72.5` |
| `unmapped` | No tenía un lugar en el destino |
| `lost` | Tenía un lugar, pero no llegó |

Las rutas no aceptan espacios ni texto libre. Eso reduce el riesgo de copiar un
dato clínico en el informe, pero no lo elimina: no escribas nombres ni
identificadores en `path` ni en `code`.

### `core_assert_no_reported_loss()`

| Argumento | Acepta | Por defecto |
|---|---|---|
| `report` | Un `data.frame` con las columnas `path`, `code` y `status`, en ese orden | Obligatorio |

Devuelve `TRUE` de forma invisible si todo está como `preserved`.

```r
ok <- core_assert_no_reported_loss(
  core_loss_report("Patient.id", "copied", "preserved")
)
ok
```

```text
[1] TRUE
```

Un informe vacío también pasa. Eso significa «nadie declaró cambios», no «se
comprobó que no los hay»:

```r
isTRUE(core_assert_no_reported_loss(core_loss_report()))
```

```text
[1] TRUE
```

## Cómo encaja con los demás paquetes

El flujo de trabajo, con lo que hace `fhircore` y lo que haces tú:

```mermaid
flowchart LR
  A["Bytes recibidos"] --> B["Huella<br/>core_wire_fingerprint"]
  A --> C["Leer el JSON<br/>(tu código)"]
  C --> D["Identidad y enlaces<br/>core_identity, core_reference"]
  D --> E["Transformar<br/>(tu código)"]
  E --> F["Informe de cambios<br/>core_loss_report"]
  F --> G{"¿Todo conservado?"}
  B --> H["Procedencia<br/>core_provenance"]
  G -->|sí| H
  G -->|no| I["Error: revisar"]
```

Es uno de los siete paquetes independientes de la misma familia:

| Paquete | Para qué sirve |
|---|---|
| **fhircore** | Versiones, identidad, referencias, huellas e informes de cambios |
| [fhirviews](https://github.com/f-slg/fhirviews) | Cliente FHIR, tablas con SQL on FHIR y construcción de recursos R4 |
| [fhirbuild](https://github.com/f-slg/fhirbuild) | Construir recursos R4 enlazados a partir de varias tablas |
| [fhiretl](https://github.com/f-slg/fhiretl) | Cargar NDJSON en SQLite de forma repetible |
| [fhirsafe](https://github.com/f-slg/fhirsafe) | Seudonimizar recursos R4 y medir el riesgo de reidentificación |
| [fhircdm](https://github.com/f-slg/fhircdm) | Vistas previas experimentales de FHIR a modelos comunes de datos, como OMOP |
| [fhirstack](https://github.com/f-slg/fhirstack) | Comprobar qué paquetes de la familia tienes y si son compatibles |

`fhircore` no depende de ninguno de los otros. En esta versión, tampoco los
demás dependen de él: usarlo como base común es un plan, no algo hecho. La
[decisión de arquitectura](docs/adr/0001-shared-core.md) (en inglés) explica
por qué.

## Formatos de entrada y salida

**Entrada.** Un recurso FHIR ya leído como lista de R, o su texto o bytes
originales. Este es el fragmento del recorrido, tal como llegó:

```json
{"resourceType":"Observation","id":"demo-o1","status":"final","subject":{"reference":"Patient/demo-p1"},"valueQuantity":{"value":72.50,"unit":"kg"}}
```

**Salida.** Listas, textos y `data.frame` normales de R. El paquete no escribe
archivos. Si quieres la procedencia en JSON, conviértela tú:

```r
cat(jsonlite::toJSON(procedencia, auto_unbox = TRUE, pretty = TRUE))
```

```text
{
  "contract": "fhircore/provenance/1",
  "fhir_version": "4.0.1",
  "input_fingerprint": "sha256:03b1211be93305d1bf6d6de5e5edb541a8eb8bd9c7cfe689027d6db3f3d13787",
  "mapping_fingerprint": "sha256:a698e84cc9b46f9a307003279e20707d5dc59b2b7effd211fc527debad647cf9"
}
```

Y el informe de cambios, en CSV:

```r
write.csv(informe, row.names = FALSE)
```

```text
"path","code","status"
"Observation.id","copied","preserved"
"Observation.subject.reference","copied","preserved"
"Observation.valueQuantity.value","decimal_scale_changed","normalized"
"Observation.valueQuantity.unit","no_column","unmapped"
"Observation.status","no_column","unmapped"
```

## Errores frecuentes

Los errores son códigos fijos en inglés, para que un script pueda
reconocerlos. No incluyen tus datos.

| Mensaje | Causa | Solución |
|---|---|---|
| `fhircore_unknown_or_unpinned_version` | Escribiste `"R4"` u otra versión que no está en la lista | Usa el número exacto: `"4.0.1"` |
| `fhircore_capability_unavailable_for_version` | La versión existe, pero la operación no está hecha en ella (por ejemplo, `"5.0.0"`) | Usa `"4.0.1"` y una operación con `available = TRUE` |
| `fhircore_unknown_capability` | El nombre de la operación no existe | Míralo en `core_capabilities()` |
| `fhircore_invalid_version_or_capability` | El argumento no es un único texto; por ejemplo, `4` en vez de `"4.0.1"` | Pasa un texto entre comillas |
| `fhircore_invalid_resource_identity` | Falta `resourceType` o `id`, el id no es texto o tiene caracteres no permitidos, o pasaste el JSON sin leer | Lee el JSON con `simplifyVector = FALSE` y revisa el id |
| `fhircore_unsupported_reference_syntax` | La referencia no tiene una forma conocida: `"123"`, `"patient/1"` o una búsqueda como `"Patient?identifier=1"` | Escribe `Tipo/id`, con mayúscula inicial |
| `fhircore_invalid_reference` | Está vacía, es `NA`, tiene espacios, termina en `/`, o la lista no trae ningún dato útil | Revisa el valor de origen; separa antes las filas sin referencia |
| `fhircore_invalid_contained_reference` | El id después de `#` tiene caracteres no permitidos, como `_` | Usa letras, números, punto o guion |
| `fhircore_invalid_absolute_reference` | La dirección lleva usuario y clave, o un puerto fuera de 1 a 65535 | Quita las credenciales y corrige el puerto |
| `fhircore_invalid_reference_type` | `type` está vacío, no es texto o tiene espacios | Corrige `type` o quítalo de la lista |
| `fhircore_reference_type_mismatch` | `type` dice una cosa y la referencia otra: `Device` y `Patient/1` | Averigua cuál es el correcto; no lo borres sin mirar |
| `fhircore_wire_payload_must_be_raw_or_text` | Pasaste una lista o varios textos | Pasa los bytes originales o un solo texto |
| `fhircore_text_payload_not_convertible_supply_raw` | El texto no se puede convertir a UTF-8 | Lee el archivo con `readBin()` y pasa los bytes |
| `fhircore_supply_raw_for_binary_payload` | El texto está marcado como `bytes` en R | Pasa los bytes (`raw`) |
| `fhircore_invalid_loss_report` | Vectores de distinto largo, un estado que no existe, un código con mayúsculas o espacios, o columnas en otro orden | Compara con las reglas de [`core_loss_report()`](#core_loss_report) |
| `fhircore_non_preserved_fields_reported` | El informe tiene campos que no están como `preserved` | Mira `informe[informe$status != "preserved", ]` y decide |
| `no se pudo encontrar la función "core_model_open"` | Esa función es del candidato 0.1.0, no de esta versión | Mira la [evidencia técnica](docs/EVIDENCIA.md) |

Para seguir con las demás filas cuando una falla, captura el código:

```r
revisar <- function(x) {
  tryCatch(core_reference(x)$kind, error = function(e) conditionMessage(e))
}
vapply(c("Patient/demo-p1", "123", "Patient/demo p1"), revisar, character(1),
       USE.NAMES = FALSE)
```

```text
[1] "relative"
[2] "fhircore_unsupported_reference_syntax"
[3] "fhircore_invalid_reference"
```

## Preguntas frecuentes

**¿Valida mis recursos?**
No. Comprueba la forma de unos pocos datos: tipo, id y referencias. Para validar
usa el validador oficial de HL7 u otro configurado para tu entorno.

**¿Por qué no admite R5?**
Porque estas funciones solo se han escrito y probado para R4. El paquete prefiere
detenerse a darte un resultado no comprobado.

**¿Puedo usar `local_key` para unir datos de dos hospitales?**
No directamente. `Patient/1` puede existir en los dos y ser personas distintas.
Guarda siempre el origen en otra columna.

**¿La huella protege la identidad del paciente?**
No. Quien tenga el mismo archivo, o pueda adivinar su contenido, obtiene la
misma huella. Trátala como un dato que puede ser sensible.

**¿Dos archivos con los mismos datos tienen la misma huella?**
Solo si son iguales byte por byte. Un espacio, otro orden de campos o un salto
de línea final la cambian.

**¿El informe de cambios se rellena solo?**
No. Contiene lo que tú declaras. Si olvidas un campo, el paquete no lo nota.

**¿Se conecta a algún servidor?**
No. Ni siquiera cuando clasifica una dirección `https://`.

**¿Tiene relación con el proyecto Android FHIR Core?**
No. Es un paquete de R independiente de OpenSRP FHIR Core.

## Seguridad, privacidad y límites

- **Solo datos ficticios.** Es una versión de desarrollo, sin aprobación para uso
  clínico ni producción.
- **No anonimiza.** Ids, claves y huellas pueden servir para reconocer a alguien.
  Protege los registros de procedencia como protegerías los datos.
- **No ejecuta nada en la red** y no escribe archivos.
- **Comprueba la forma, no el significado.** No revisa que el tipo de recurso
  exista, ni los campos obligatorios, ni los códigos, ni los perfiles.
- **No resuelve referencias.** Una referencia `relative` puede apuntar a una ficha
  que no existe.
- **La revisión de direcciones es parcial.** Mira el nombre del servidor y el
  puerto. No confirma que la dirección completa sea válida ni que haya un
  servidor FHIR. Los dominios con letras no ASCII se rechazan.
- **Los informes de cambios son declaraciones.** Que no haya pérdidas declaradas
  no prueba que la transformación sea correcta.
- **La interfaz puede cambiar** antes de la primera versión estable.

No publiques datos reales, claves ni direcciones privadas en los issues. Para
avisar de un fallo de seguridad, lee [SECURITY.md](SECURITY.md).

## Estado, versiones y evidencia

| Versión | Dónde está | Situación |
|---|---|---|
| **0.0.0.9000** | El código que acompaña a este README | Desarrollo. Nueve funciones, solo R4 |
| 0.1.0 (candidato) | Commit [`af19c2e`](https://github.com/f-slg/fhircore/tree/af19c2e66c9910ada47d05b273dc464cea5b518f) | Propuesto y probado aparte. Sin publicar |

Ninguna versión se ha enviado a CRAN. El candidato añade lectura de modelos
locales, comparación de versiones y registros de identidad por origen. Sus
instrucciones, cifras, ejecuciones de CI, huellas y límites están completos en
[docs/EVIDENCIA.md](docs/EVIDENCIA.md). Esas pruebas se hicieron sobre commits
concretos y no demuestran nada sobre otras versiones.

Los cambios de esta versión están en [NEWS.md](NEWS.md) y los planes en
[ROADMAP.md](ROADMAP.md), ambos en inglés.

## Desarrollo y pruebas

Con el repositorio clonado, desde la carpeta que lo contiene:

```sh
R CMD build fhircore
R CMD check --no-manual fhircore_0.0.0.9000.tar.gz
```

Necesitas `digest` y `testthat` (3.0.0 o posterior). El flujo de GitHub Actions
del repositorio está configurado para hacer la misma comprobación en Linux,
Windows y macOS.

| Carpeta | Contenido |
|---|---|
| `R/core.R` | Todo el código |
| `tests/testthat/` | Pruebas con datos inventados |
| `inst/examples/synthetic.R` | Un ejemplo corto que se instala con el paquete |
| `docs/` | Arquitectura y evidencia técnica |

Para contribuir, lee [CONTRIBUTING.md](CONTRIBUTING.md). Abre un issue con la
versión, una entrada ficticia y lo que esperabas. Añade pruebas a cada cambio.

## Cómo citar

Usa los datos de [CITATION.cff](CITATION.cff) e indica el commit exacto, porque
el número 0.0.0.9000 no identifica una versión única:

> Salas Guerrero, R. F. *fhircore: Shared Version and Identity Primitives for FHIR
> Workflows*. Paquete de R, versión 0.0.0.9000, commit «sha».
> <https://github.com/f-slg/fhircore>

## Licencia y marcas

[MIT](LICENSE.md) para el código y la documentación originales. Los nombres y
metadatos de versiones que provienen de la especificación CC0 se atribuyen a
Health Level Seven International. Otros artefactos y modelos de HL7 quedan
sujetos a sus propios términos.

HL7® y FHIR® son marcas registradas de Health Level Seven International. Su
mención no constituye respaldo, certificación ni afiliación. La autorización
escrita para el nombre propuesto y la revisión de publicación del mantenedor
siguen pendientes ([lista previa](https://github.com/f-slg/fhircore/blob/af19c2e66c9910ada47d05b273dc464cea5b518f/cran-comments.md)).
