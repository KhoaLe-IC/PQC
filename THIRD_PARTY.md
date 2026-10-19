# Third-party material and repository boundaries

## SPHINCS+ reference software

- Checkout: `software/sphincsplus-dev`
- Origin: https://github.com/quannguyen247/sphincsplus-dev
- Managed as a submodule; preserve upstream copyright/license files.
- The submodule has local modifications. A parent-repository commit records only a commit ID, not uncommitted changes inside it. Review those separately before publishing.

## WOTS engine

- Local checkout: `../PQC-local/checkouts/WOTS_Engine/`
- Origin: https://github.com/KhoaLe-IC/wots_engine
- Independent Git repository with local modifications; excluded from the parent repository by design. Publish its changes through that repository, or explicitly choose a different integration strategy later.

## Papers, standards and reports

Downloaded PDFs, research reports and archived reference graphics have been moved to `../PQC-local/`. They retain their authors' rights. Moving the working files does not remove copies already present in the parent Git history. Review that history before publishing the existing repository.

## Project license

No project-wide license was selected during reorganization. Choose a license for original work explicitly; it must not override upstream licenses or publication rights. Public GitHub visibility alone is not a license grant.

## SHAKE256 RTL snapshot

- Path: `hardware/third_party/keccak-mlkem`
- Origin: https://github.com/quannguyen247/keccak-mlkem
- Revision: `ba2f2e0748f144f6d86954d92253bfa5ebea4f02`
- Tracked files copied unchanged, including upstream LICENSE and notices; provenance and SHA-256 hashes in UPSTREAM.json. No nested Git metadata or upstream build outputs imported. This is vendored source, not our original implementation.
