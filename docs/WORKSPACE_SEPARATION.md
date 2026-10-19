# Workspace separation

Final layout: `PQC/PQC-git/` and `PQC/PQC-local/`.

Public: implementation sources, tests, current design documentation, lessons, scripts, templates and attributed source dependencies. Local: downloaded references, research reports, personal notes, old specifications/graphics, editor configuration and independent WOTS checkout.

The existing parent `.git` directory moved into `PQC-git/`; history and index were preserved. WOTS retains its own `.git`; SPHINCS+ remains a submodule in the public project. No commits or pushes were made. These are separate content areas, not synchronized copies.

Checks: first-party Markdown links pass; stale upstream SHAKE README links are reported separately by the checker. Imported SHAKE file hashes remain unchanged. Python checker/generator compilation and git diff --check pass. Limited working-tree credential scan found no candidates. Nested repositories and Git history were not scanned.

**History limitation:** previously tracked local documents can remain in old commits. See PUBLISHING.md before public release; moving working files does not purge history.

Local move record: `PQC-local/SEPARATION_MANIFEST.json`.
