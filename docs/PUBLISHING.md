# Publishing the public PQC project

Run Git commands from `PQC-git/`. `PQC-local/` is its sibling and is not part of its working tree.

1. Review `git status` and stage the intended moves after inspection. No staging, commit or push was performed during separation.
2. Review third-party notices and choose a license for original work.
3. **Existing Git history may still contain previously tracked PDFs/reports.** Moving those files out of the working tree does not remove them from old commits. Before public release, choose whether to publish reviewed existing history or create a separate clean-history publication copy. History was not rewritten automatically.
4. The WOTS checkout is at `../PQC-local/checkouts/WOTS_Engine/` and publishes independently. SPHINCS+ is a submodule; its local edits need separate review/commits. A parent commit does not include uncommitted submodule files.
5. Run `python3 scripts/check_repository.py`, `git diff --check` and the required design checks. Nested repositories/history are outside the checker scope.
6. Configure the root repository remote and test a fresh recursive clone after publication.

An earlier working-file backup exists at `../../PQC-backups/before-reorganization-2026-10-19.tar.gz`. No hardware verification is implied by file organization.
