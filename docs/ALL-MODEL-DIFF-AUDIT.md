# All official base models: bounded metadata and adjacent structural QA

This independent QA branch is based on verified development commit
05c2a73b8d82678a2fbaabf9ca66baee63d4e351 (PR #1 remains untouched).

A single standard Ubuntu job uses the already pinned six official releases
DSTU2 1.0.2, STU3 3.0.2, R4 4.0.1, R4B 4.3.0, R5 5.0.0 and experimental
R6 6.0.0-snapshot1. Existing bounded package downloader verifies the recorded
archive hashes; local handles verify the approved recorded byte-manifests and
exact catalog. No HFS server, third-party service or instance data is used.
DSTU1 0.0.82 remains a historical Profile index, not a modern schema import.

For every concrete and abstract base definition, assert exact metadata
category/abstract flag, root path, element path, cardinality range, choice
marker, and agreement of exposed codes/profile arrays/target arrays with
retained exact per-type metadata. Require known **776 concrete snapshots**
and **39,189 concrete element rows**, verify separately counted abstracts,
row-resource candidates and special payload types (Bundle, Parameters, Binary).
This is schema metadata introspection, not validation of instances or clinical
meaning.

For each of five adjacent modern releases, compare all common **exact concrete
resource names** using the same shared core_model_diff API. Verify every
source and target element index appears exactly once, status counts reconcile,
ambiguous repeated groups are not guessed, and no mapping/equivalence flag
is asserted. Distinguish exact added/removed resource names from added/removed
paths within common models; no inferred rename. Repeat the complete diff
matrix, require identical per-resource and per-pair CSV bytes by SHA-256.
Log compact version and pair summaries with exact CSV hashes; temporary files
deleted, no CI artifacts or schema copies uploaded.

No claim of resource construction, transformations, terminology,
profile/clinical validation or government readiness.
