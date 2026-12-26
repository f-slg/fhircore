# fhircore

**Núcleo compartido y versionado para flujos interoperables en R.**

[English](README.md) · [Hoja de ruta](ROADMAP.md)

Previsualización de desarrollo `0.0.0.9000`. No es un servidor FHIR, un
constructor ni un validador certificado y no tiene relación con el proyecto
Android OpenSRP FHIR Core.

## Responsabilidades

- **fhircore**: contratos de versiones, identificación y referencias, huellas
  de los bytes originales y reportes de pérdida.
- **fhirviews**: cliente FHIR y motor de analítica.
- **fhirbuild**: construcción explícita de recursos y grafos.
- **fhiretl**: orquestación, extracción, transformación y publicación verificable.
- **fhirstack**: integración y compatibilidad del conjunto de paquetes.

Los demás paquetes todavía no dependen de fhircore. La migración futura
de las primitivas evitará replicar constructores o evaluadores existentes.

## Inicio

```r
install.packages("remotes")
remotes::install_github("f-slg/fhircore")
library(fhircore)
core_versions()
core_capabilities()
core_identity(list(resourceType = "Patient", id = "synthetic-01"))
core_reference("Observation/example/_history/2")
core_provenance('{"value":0.50}', "mapping-v1")
```

R4 4.0.1 tiene un conjunto acotado de primitivas. R4B y R5 están planificados.
R6 6.0.0-snapshot1 (septiembre de 2026) está únicamente en el catálogo,
sin capacidad de ejecución. Todas las puertas exigen una versión exacta y
una capacidad implementada.

Las claves locales no identifican a una persona globalmente. La clasificación
de referencias no realiza resolución ni verifica perfiles o contenido clínico.
Las huellas SHA-256 distinguen los bytes de `0.50` y `0.5`; no se
reconstruyen bytes originales desde una lista de R ni se garantiza anonimato.

```r
report <- core_loss_report("Patient.id", "copied", "preserved")
core_assert_no_reported_loss(report)
```

Los reportes de pérdidas reciben caminos de esquema, códigos de máquina y
estados explícitos. La ausencia de pérdidas reportadas no demuestra que una
transformación sea correcta ni completa.

Consulta la [decisión de arquitectura](docs/adr/0001-shared-core.md) para
la adopción futura del núcleo Rust/ER7 compartido. La suite inicial está
deliberadamente limitada; el estado de las pruebas se debe comprobar en CI.

### Verificación institucional en desarrollo

El registro distingue versiones y artefactos exactos de HL7 v2, CDA R2.0,
interacciones V3 NE2008 y FHIR. Los contratos de transformación son solo
metadatos; no ejecutan conversiones. El índice de identidad detecta claves
repetidas dentro de un ámbito sin fusionar personas, y la verificación de
tipo de referencia es léxica, no resolución. Pruebas sintéticas reproducibles
de 1.000, 10.000 y 100.000 (manual, acotada); no contienen datos reales ni
acreditan validación clínica o conformidad institucional. Consulte
[el plan de verificación](docs/INSTITUTIONAL-QA.md).

### Modelos FHIR versionados

Inventario local de StructureDefinition por versión exacta: DSTU2, STU3,
R4, R4B, R5 y R6 snapshot1 experimental; DSTU1 tiene un índice histórico
Profile en lugar de importar definiciones modernas. R4 distingue 143 recursos
orientados a filas de Bundle, Parameters y Binary (146 tipos concretos), sin
confundir inventario con compatibilidad de construcción o validación clínica.
La importación de los seis paquetes oficiales se ejecutó en CI; el catálogo de tipos y hashes observados se conserva por separado de las pruebas sintéticas. [Plan de modelos](docs/MODEL-INVENTORY.md).

### Identidades multisistema

El registro de identidad conserva origen confiable, versión FHIR exacta,
recurso e historial cuando existe. Detecta repeticiones y ambigüedad sin
fusionar pacientes. Las referencias locales y contenidas conservan su ámbito;
las referencias absolutas y lógicas no se resuelven. No es un MPI clínico ni
un algoritmo de equivalencia entre personas.

`core_model_diff()` compara metadatos estructurales de dos definiciones base
verificadas: rutas, cardinalidades, elecciones, tipos y segmentos repetidos.
Mantiene la ambigüedad sin inferir renombres, equivalencia clínica o pérdida
real de datos en una transformación.
