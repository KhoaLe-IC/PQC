# Repository reorganization review

Date: 2026-10-19.

## Result

Consolidated reference documents, learning material, hardware/software directories and templates into the root layout described by README.md. Current design context and diagrams are together under design/slh-dsa; generator scripts are under scripts/diagrams. Root AI entry links and existing local Markdown links were rebased. The original WOTS independent checkout and SPHINCS+ reference checkout retain their Git metadata and local edits. Added missing SPHINCS+ submodule metadata for its new path.

## Verification performed

- Diagram generation from the new scripts directory: passed.
- Python compilation of repository checker and diagram scripts: passed.
- Local Markdown links checked: 289; missing targets: 0 (nested repositories and fenced examples excluded).
- Files at or above 100 MiB: 0 in the checked working tree.
- Limited credential-pattern candidates: 0; patterns cover recognizable GitHub tokens, AWS access-key IDs and private-key headers. This is not a full security audit and excludes nested repositories and Git history.
- Original PDF/DOCX contents compared against external backup using SHA-256: preserved.
- git diff --check: passed.
- Native draw.io structure validation rerun; results in design/slh-dsa/diagrams/current/skill-validation.txt. Existing FSM edge crossing remains; no RTL simulation or FPGA compilation was performed.

## Publication decisions still needed

- Resolve redistribution rights for included papers, reports and reference graphics; select an original-work license. Nothing was deleted or retroactively removed from history for licensing reasons.
- Review local edits in WOTS_Engine and software/sphincsplus-dev separately. Parent Git commits cannot include uncommitted nested changes.
- Review and stage the filesystem moves, including the old-to-new SPHINCS+ gitlink and .gitmodules, before committing. Git may show deletions plus untracked destinations until staging allows rename detection.
- Configure a root GitHub remote and test a fresh recursive clone after publication. No stage, commit, push or history rewrite was performed.

Backup: ../PQC-backups/before-reorganization-2026-10-19.tar.gz (working files; excludes Git metadata). Move map: REORGANIZATION.json. Existing nested checkout changes were preserved, not incorporated into parent history.
